# Error Handling

Every non-2xx response and every transport failure throws `CryptohopperError`. Same shape as the Node/Python/Go/Ruby/Rust/PHP/Dart SDKs, laid out as a Swift `struct` with public `let` fields and an enum-typed `code`:

```swift
public struct CryptohopperError: Error, CustomStringConvertible, Equatable {
    public let code: Code              // enum with .other(String) for forward compat
    public let status: Int             // 0 for transport-level failures
    public let message: String
    public let serverCode: Int?        // numeric Cryptohopper code (or nil)
    public let ipAddress: String?      // server-reported caller IP (or nil)
    public let retryAfterMs: Int?      // parsed Retry-After (only on 429)
}
```

`CryptohopperError` is `Equatable` and `Hashable` — useful for reducer state and Snapshot tests.

## The `Code` enum

```swift
public enum Code: Equatable, Hashable {
    case validationError
    case unauthorized
    case forbidden
    case notFound
    case conflict
    case rateLimited
    case serverError
    case serviceUnavailable
    case deviceUnauthorized
    case networkError
    case timeout
    case unknown
    case other(String)  // server returned something the SDK didn't recognise
}
```

The `.other(String)` case carries forward any new server-side codes the SDK predates — your `switch` doesn't need an SDK update to handle them.

| Case | HTTP | When you'll see it | Recover by |
|---|---|---|---|
| `.validationError` | 400, 422 | Missing or malformed parameter | Fix the request |
| `.unauthorized` | 401 | Token missing, wrong, or revoked | Re-auth |
| `.deviceUnauthorized` | 402 | Internal Cryptohopper device-auth flow rejected you | Shouldn't happen via the public API; contact support |
| `.forbidden` | 403 | Scope missing, or IP not allowlisted | Check `error.ipAddress`; add to allowlist |
| `.notFound` | 404 | Resource or endpoint doesn't exist | Check the ID; check you're using the latest SDK |
| `.conflict` | 409 | Resource is in a conflicting state | Cancel the existing job or wait |
| `.rateLimited` | 429 | Bucket exhausted | The SDK auto-retries; see [Rate Limits](Rate-Limits.md) |
| `.serverError` | 500–502, 504 | Cryptohopper's end | Retry with back-off |
| `.serviceUnavailable` | 503 | Planned maintenance or downstream outage | Respect `retryAfterMs`; retry |
| `.networkError` | — | DNS failure, TCP reset, TLS handshake failure | Retry; check your network |
| `.timeout` | — | Hit the client-side `timeout:` (covers connect AND body since iter-18) | Retry; bump timeout if legitimately slow |
| `.unknown` | any | The SDK's status-mapping fall-through (rare; used for unmapped 4xx) | Inspect `error.status` and `error.message` |
| `.other(String)` | any | Server returned a code the SDK didn't recognise | Pass through; future-proof your handler |

The `.rawValue` string is stable across SDK versions.

## Discriminating with `switch`

```swift
do {
    _ = try await client.hoppers.get("999999")
} catch let error as CryptohopperError {
    switch error.code {
    case .unauthorized, .forbidden, .deviceUnauthorized:
        try await handleAuth(error)
    case .validationError:
        logger.warning("bad request: \(error.message)")
    case .notFound:
        // expected
        break
    case .conflict:
        try await retryOrSkip()
    case .rateLimited:
        // SDK already retried; back off harder
        if let ms = error.retryAfterMs {
            try await Task.sleep(for: .milliseconds(ms))
        }
    case .serverError, .serviceUnavailable:
        scheduleRetry()
    case .networkError, .timeout:
        retryNow()
    case .other(let raw):
        logger.warning("Unknown server code: \(raw)")
    case .unknown:
        throw error
    }
}
```

Swift's `switch` is exhaustiveness-checked for plain enum cases — you'll get a compile-time warning if you miss one. The `.other(String)` and `.unknown` cases need explicit handling.

### Pattern matching with `if case`

For a single-arm check:

```swift
if case .rateLimited = error.code {
    // back off
}
```

Or with binding:

```swift
if case let .other(raw) = error.code {
    print("New server code: \(raw)")
}
```

## Distinguishing TIMEOUT from NETWORK_ERROR

A `.timeout` is recoverable by **raising your `timeout:` value** and retrying; a `.networkError` typically requires **fixing your network** (DNS, firewall, no signal). Treat them differently:

```swift
do {
    return try await client.user.get()
} catch let error as CryptohopperError where error.code == .timeout {
    logger.info("Cryptohopper slow — retrying with longer deadline")
    let patient = try Client(apiKey: token, timeout: 120)
    return try await patient.user.get()
} catch let error as CryptohopperError where error.code == .networkError {
    throw NetworkUnavailable(error)
}
```

## A robust retry wrapper

```swift
func withRetry<T>(
    _ fn: () async throws -> T,
    maxAttempts: Int = 5,
    baseMs: Int = 500
) async throws -> T {
    let transient: Set<CryptohopperError.Code> = [
        .serverError, .serviceUnavailable, .networkError, .timeout
    ]

    for attempt in 1...maxAttempts {
        do {
            return try await fn()
        } catch let error as CryptohopperError {
            guard transient.contains(error.code), attempt < maxAttempts else { throw error }
            let waitMs = error.retryAfterMs ?? baseMs * (1 << (attempt - 1))
            try await Task.sleep(for: .milliseconds(waitMs))
        }
    }
    throw CancellationError()  // unreachable; pacify the compiler
}

let hoppers = try await withRetry { try await client.hoppers.list() }
```

Don't include `.rateLimited` in `transient` — the SDK already retries 429s internally. Wrapping it here would multiply attempts unhelpfully.

## OSLog integration

For OSLog (Swift's stdlib structured logger), pull individual fields:

```swift
import OSLog

let logger = Logger(subsystem: "com.example.app", category: "cryptohopper")

catch let error as CryptohopperError {
    logger.error("""
        Cryptohopper failed: code=\(error.code.rawValue, privacy: .public) \
        status=\(error.status) \
        server_code=\(String(describing: error.serverCode), privacy: .public) \
        ip=\(error.ipAddress ?? "nil", privacy: .private(mask: .hash)) \
        message=\(error.message, privacy: .private)
        """)
}
```

Use `privacy: .private(mask: .hash)` on `ipAddress` so the IP is hashed in production logs (developer setting in Console.app reveals it during debugging).

## SwiftUI integration

For SwiftUI apps, surface errors to the UI through your state model. With `@Observable` (Swift 5.9+):

```swift
@Observable
final class HopperListVM {
    var hoppers: [Any] = []
    var error: CryptohopperError?

    let client: Client

    init(client: Client) { self.client = client }

    func load() async {
        do {
            self.hoppers = try await client.hoppers.list() as? [Any] ?? []
            self.error = nil
        } catch let e as CryptohopperError {
            self.error = e
        } catch {
            // shouldn't happen; SDK only throws CryptohopperError
            assertionFailure("unexpected: \(error)")
        }
    }
}

struct HopperList: View {
    @State var vm = HopperListVM(client: client)

    var body: some View {
        Group {
            if let e = vm.error {
                ErrorBanner(error: e, retry: { Task { await vm.load() } })
            } else {
                List(vm.hoppers, id: \.id) { hopper in /* ... */ }
            }
        }
        .task { await vm.load() }
        .refreshable { await vm.load() }
    }
}

struct ErrorBanner: View {
    let error: CryptohopperError
    let retry: () -> Void

    var body: some View {
        switch error.code {
        case .networkError:
            ContentUnavailableView("You're offline", systemImage: "wifi.slash")
        case .timeout:
            ContentUnavailableView("Slow connection", systemImage: "tortoise")
        case .unauthorized:
            Button("Sign in again", action: retry)
        default:
            ContentUnavailableView(
                "Error: \(error.code.rawValue)",
                systemImage: "exclamationmark.triangle",
                description: Text(error.message)
            )
        }
    }
}
```

## Testing your error handlers

The SDK ships a `MockHTTPClient` (in the test target). For your own tests, conform to `HTTPClient` directly:

```swift
struct StubHTTPClient: HTTPClient {
    let stub: (URLRequest) async throws -> (Data, HTTPURLResponse)

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        try await stub(request)
    }
}

func test429Path() async throws {
    let stub = StubHTTPClient { req in
        let response = HTTPURLResponse(
            url: req.url!,
            statusCode: 429,
            httpVersion: "HTTP/1.1",
            headerFields: ["Retry-After": "1"]
        )!
        return (Data(#"{"message":"slow"}"#.utf8), response)
    }
    let client = try Client(apiKey: "test", maxRetries: 0, httpClient: stub)

    do {
        _ = try await client.user.get()
        XCTFail("expected throw")
    } catch let error as CryptohopperError {
        XCTAssertEqual(error.code, .rateLimited)
        XCTAssertEqual(error.retryAfterMs, 1000)
    }
}
```
