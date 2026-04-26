# Getting Started

## Install

### Swift Package Manager

In `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/cryptohopper/cryptohopper-swift-sdk.git", from: "0.1.0-alpha.1"),
],
targets: [
    .target(name: "MyApp", dependencies: [
        .product(name: "Cryptohopper", package: "cryptohopper-swift-sdk")
    ]),
]
```

### Xcode

**File → Add Package Dependencies** → paste `https://github.com/cryptohopper/cryptohopper-swift-sdk.git` → choose your version rule.

### Requirements

- Swift 5.9+
- iOS 13+ / macOS 10.15+ / tvOS 13+ / watchOS 6+ / Linux (via `FoundationNetworking`)

## First call

```swift
import Cryptohopper
import Foundation

@main
struct App {
    static func main() async throws {
        let token = ProcessInfo.processInfo.environment["CRYPTOHOPPER_TOKEN"]!
        let client = try Client(apiKey: token)

        do {
            let me = try await client.user.get() as? [String: Any]
            print("Logged in as: \(me?["email"] ?? "unknown")")

            let ticker = try await client.exchange.ticker(
                exchange: "binance",
                market: "BTC/USDT"
            ) as? [String: Any]
            print("BTC/USDT: \(ticker?["last"] ?? "?")")
        } catch let error as CryptohopperError {
            print("\(error.code.rawValue) (\(error.status)): \(error.message)")
        }
    }
}
```

`Client` is a struct that holds resource handles — cheap to construct, safe to share. The underlying `Transport` is an `actor`, so concurrent calls from multiple tasks are serialized cleanly without you doing anything.

## Getting a token

Every request (except a handful of public endpoints like `/exchange/ticker`) needs an OAuth2 bearer token. Create one via **Developer → Create App** on [cryptohopper.com](https://www.cryptohopper.com) and complete the consent flow. The token is a 40-character opaque string.

For a CLI tool or server-side Swift:

```bash
export CRYPTOHOPPER_TOKEN=<your-token>
```

For an iOS / macOS app, **never** ship a token in your binary. The right pattern:

- Use `ASWebAuthenticationSession` (iOS 12+ / macOS 10.15+) to launch the OAuth consent flow in a sandboxed system browser.
- Capture the redirect URL via a registered custom URL scheme (`Info.plist` → `CFBundleURLTypes`).
- Store the resulting bearer token in **Keychain** via `Security.framework` or a wrapper like [KeychainAccess](https://github.com/kishikawakatsumi/KeychainAccess).

## Idiomatic patterns

### `do/catch` with typed errors

The SDK throws `CryptohopperError`. Use a typed catch with `.code` pattern matching:

```swift
do {
    _ = try await client.hoppers.get("999999")
} catch let error as CryptohopperError {
    switch error.code {
    case .notFound:
        // expected — 404
        break
    case .unauthorized:
        try await refreshToken()
        // retry
    case .rateLimited:
        // SDK already retried; back off harder
        if let ms = error.retryAfterMs {
            try await Task.sleep(for: .milliseconds(ms))
        }
    case .forbidden:
        print("Blocked from \(error.ipAddress ?? "unknown IP")")
    case .other(let raw):
        // Server returned a code the SDK doesn't recognise yet — don't crash.
        print("Unknown server code: \(raw)")
    default:
        throw error
    }
}
```

The `.other(String)` enum case catches new server-side codes the SDK predates. Always include a `default` arm for forward compatibility.

### Structured concurrency

The SDK fits cleanly into Swift's structured-concurrency model. Every method is `async throws`. Use `async let` or `withThrowingTaskGroup` for parallelism:

```swift
async let me = client.user.get()
async let ticker = client.exchange.ticker(exchange: "binance", market: "BTC/USDT")

let (user, btc) = try await (me, ticker)
```

### Customising the client

```swift
import Foundation
import Cryptohopper

let client = try Client(
    apiKey:     ProcessInfo.processInfo.environment["CRYPTOHOPPER_TOKEN"]!,
    appKey:     ProcessInfo.processInfo.environment["CRYPTOHOPPER_APP_KEY"],
    baseURL:    "https://api.cryptohopper.com/v1",
    timeout:    30,                           // TimeInterval, seconds
    maxRetries: 3,                            // 429 backoff; 0 disables
    userAgent:  "my-app/1.0"
)
```

### Bringing your own `HTTPClient`

If you need custom transport — proxies, custom certificate pinning on iOS, OpenTelemetry tracing — implement the `HTTPClient` protocol:

```swift
public protocol HTTPClient: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}
```

Conform with whatever transport you want:

```swift
struct PinnedHTTPClient: HTTPClient {
    let session: URLSession  // configured with a delegate that pins certs

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw CryptohopperError(code: .networkError, message: "Non-HTTP", status: 0)
        }
        return (data, http)
    }
}

let client = try Client(apiKey: token, httpClient: PinnedHTTPClient(session: pinned))
```

When you supply a custom `HTTPClient`, you own its lifecycle — the SDK won't tear it down for you. The default `URLSessionHTTPClient` constructed by the SDK applies your `timeout:` to both the idle and total deadlines (a `URLSessionHTTPClient.withTotalTimeout(_:)` factory sets `timeoutIntervalForRequest` and `timeoutIntervalForResource` together so body reads can't exceed the budget).

## Common pitfalls

**`CryptohopperError [VALIDATION_ERROR/0]: apiKey must not be empty`** — the `apiKey:` argument was empty. Most often: `ProcessInfo.processInfo.environment["..."]` returned `nil` and you force-unwrapped it. Validate at startup:

```swift
guard let token = ProcessInfo.processInfo.environment["CRYPTOHOPPER_TOKEN"], !token.isEmpty else {
    fatalError("CRYPTOHOPPER_TOKEN is not set")
}
```

**`URLError.appTransportSecurityRequiresSecureConnection` on macOS / iOS** — App Transport Security blocks plain HTTP. Cryptohopper's API is HTTPS, so this only fires if you pointed `baseURL` at a local dev server with `http://`. Either run your dev server with TLS or add an ATS exception for the dev domain in `Info.plist`.

**`The certificate for this server is invalid`** — corporate proxy or self-signed root CA. Don't disable App Transport Security globally. Either install the corporate CA into the device's trust store, or implement a `URLSessionDelegate` that handles `urlSession(_:didReceive:completionHandler:)` and pin the right cert.

**Background-app cancellation** — when an iOS app goes to background, in-flight URLSession requests can be killed by the system. Wrap critical calls in `BGTaskScheduler` work or check `UIApplication.shared.applicationState` before dispatching long requests. The SDK surfaces background termination as `CryptohopperError(code: .networkError)`.

**`UNAUTHORIZED` on every call** — token wrong, expired, or revoked. Visit the app page in the Cryptohopper dashboard.

**`FORBIDDEN` from a mobile app** — IP allowlisting at the OAuth-app level rarely makes sense for mobile clients (carrier IP rotation). If you see this in production, your app's OAuth registration probably has IP allowlisting on by mistake — disable it for mobile-distributed apps.

## Type signatures

Response shapes are returned as `Any?` (typically `[String: Any]` or `[Any]` after casting) because the Cryptohopper API hasn't been frozen into stable typed models. To layer typed parsing on top, decode through `JSONDecoder` + `Codable`:

```swift
struct Hopper: Codable {
    let id: Int
    let name: String
    let exchange: String
    let enabled: Bool
}

let raw = try await client.hoppers.get("42")
let data = try JSONSerialization.data(withJSONObject: raw as Any)
let hopper = try JSONDecoder().decode(Hopper.self, from: data)
```

A future SDK version may ship typed response structs as a feature flag — file an issue if you'd benefit.

## Next steps

- [Authentication](Authentication.md) — bearer flow, app keys, ASWebAuthenticationSession, refresh-token pattern, custom HTTPClient
- [Error Handling](Error-Handling.md) — every error code, switch over the enum, retry wrapper, OSLog integration
- [Rate Limits](Rate-Limits.md) — auto-retry, customising back-off, capping concurrency with task groups
