import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Pluggable HTTP layer. The default implementation wraps `URLSession`;
/// tests inject `MockHTTPClient` to record requests and serve canned
/// responses without touching the network.
public protocol HTTPClient: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// `URLSession`-backed default implementation.
public struct URLSessionHTTPClient: HTTPClient {
    public let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    /// Build a `URLSessionHTTPClient` whose underlying session enforces a
    /// total per-request deadline matching `timeout`. `Transport` uses this
    /// when no custom session is supplied — `URLSession.shared` defaults
    /// `timeoutIntervalForResource` (the total deadline) to 7 days, so a
    /// slow body could otherwise hang forever. Setting both
    /// `timeoutIntervalForRequest` (idle) and `timeoutIntervalForResource`
    /// (total) bounds the call to the user's configured timeout.
    static func withTotalTimeout(_ timeout: TimeInterval) -> URLSessionHTTPClient {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout
        return URLSessionHTTPClient(session: URLSession(configuration: config))
    }

    /// Uses a `dataTask` + `withCheckedThrowingContinuation` shim instead of
    /// `URLSession.data(for:)` so it compiles on every platform we target —
    /// the modern API is iOS 15 / macOS 12+ on Apple platforms and Swift 6
    /// on Linux. The shim is portable and equivalent in behaviour.
    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response): (Data, URLResponse) = try await withCheckedThrowingContinuation { cont in
            let task = session.dataTask(with: request) { data, response, error in
                if let error {
                    cont.resume(throwing: error)
                } else if let data, let response {
                    cont.resume(returning: (data, response))
                } else {
                    cont.resume(throwing: CryptohopperError(
                        code: .networkError,
                        message: "URLSession returned no data and no error",
                        status: 0
                    ))
                }
            }
            task.resume()
        }
        guard let http = response as? HTTPURLResponse else {
            throw CryptohopperError(
                code: .networkError,
                message: "Non-HTTP response",
                status: 0
            )
        }
        return (data, http)
    }
}

/// Internal transport. Resources call this; SDK users go through `Client`.
public actor Transport {
    public static let defaultBaseURL = "https://api.cryptohopper.com/v1"
    public static let defaultTimeout: TimeInterval = 30
    public static let defaultMaxRetries = 3

    private let apiKey: String
    private let appKey: String?
    private let baseURL: String
    private let timeout: TimeInterval
    private let maxRetries: Int
    private let userAgent: String?
    private let httpClient: HTTPClient

    public init(
        apiKey: String,
        appKey: String? = nil,
        baseURL: String? = nil,
        timeout: TimeInterval = defaultTimeout,
        maxRetries: Int = defaultMaxRetries,
        userAgent: String? = nil,
        httpClient: HTTPClient? = nil
    ) {
        precondition(!apiKey.isEmpty, "apiKey must not be empty")
        self.apiKey = apiKey
        self.appKey = appKey
        self.baseURL = (baseURL ?? Self.defaultBaseURL).trimmingTrailingSlashes()
        self.timeout = timeout
        self.maxRetries = maxRetries
        self.userAgent = userAgent
        // When no custom HTTPClient is supplied, build one whose URLSession
        // enforces `timeout` as a total deadline (not just an idle one).
        // Custom HTTPClient implementations are responsible for their own
        // timeout policy.
        self.httpClient = httpClient ?? URLSessionHTTPClient.withTotalTimeout(timeout)
    }

    /// Perform a request against the Cryptohopper API. Unwraps the standard
    /// `{"data": ...}` envelope and retries on HTTP 429 up to `maxRetries`.
    public func request(
        method: String,
        path: String,
        query: [String: Any]? = nil,
        body: [String: Any]? = nil
    ) async throws -> Any? {
        var attempt = 0
        while true {
            do {
                return try await send(method: method, path: path, query: query, body: body)
            } catch let error as CryptohopperError {
                if error.code != .rateLimited || attempt >= maxRetries {
                    throw error
                }
                let waitMs = error.retryAfterMs ?? Int(1000 * pow(2.0, Double(attempt)))
                if waitMs > 0 {
                    try await Task.sleep(nanoseconds: UInt64(waitMs) * 1_000_000)
                }
                attempt += 1
            }
        }
    }

    private func send(
        method: String,
        path: String,
        query: [String: Any]?,
        body: [String: Any]?
    ) async throws -> Any? {
        let url = try buildURL(path: path, query: query)
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = method.uppercased()

        for (key, value) in buildHeaders(hasBody: body != nil) {
            request.setValue(value, forHTTPHeaderField: key)
        }

        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
        }

        let (data, response): (Data, HTTPURLResponse)
        do {
            (data, response) = try await httpClient.send(request)
        } catch let error as CryptohopperError {
            throw error
        } catch {
            // URLSession wraps cancellation as URLError.cancelled.
            if let urlErr = error as? URLError, urlErr.code == .timedOut {
                throw CryptohopperError(
                    code: .timeout,
                    message: "Request timed out after \(Int(timeout))s",
                    status: 0
                )
            }
            throw CryptohopperError(
                code: .networkError,
                message: "Could not reach \(baseURL): \(error.localizedDescription)",
                status: 0
            )
        }

        return try handleResponse(data: data, response: response)
    }

    private func buildURL(path: String, query: [String: Any]?) throws -> URL {
        let fullPath = path.hasPrefix("/") ? path : "/\(path)"
        var components = URLComponents(string: baseURL + fullPath)
        if let query, !query.isEmpty {
            let items: [URLQueryItem] = query.compactMap { key, value in
                if value is NSNull { return nil }
                if Mirror(reflecting: value).displayStyle == .optional, "\(value)" == "nil" { return nil }
                return URLQueryItem(name: key, value: "\(value)")
            }
            if !items.isEmpty {
                // Read existing items into a local first — Swift's exclusive-
                // access rule rejects reading `components?.queryItems` inside
                // the same expression that modifies it.
                let existing = components?.queryItems ?? []
                components?.queryItems = existing + items
            }
        }
        guard let url = components?.url else {
            throw CryptohopperError(
                code: .unknown,
                message: "Invalid URL components for path \(path)",
                status: 0
            )
        }
        return url
    }

    private func buildHeaders(hasBody: Bool) -> [String: String] {
        // Cryptohopper Public API v1 uses `access-token: <token>`, not the
        // OAuth2-conventional `Authorization: Bearer <token>`. The gateway
        // in front of the API rejects Bearer with a SigV4 parse error.
        var headers = [
            "access-token": apiKey,
            "Accept": "application/json",
            "User-Agent": buildUserAgent(),
        ]
        if let appKey, !appKey.isEmpty {
            headers["x-api-app-key"] = appKey
        }
        if hasBody {
            headers["Content-Type"] = "application/json"
        }
        return headers
    }

    private func buildUserAgent() -> String {
        let base = "cryptohopper-sdk-swift/\(sdkVersion)"
        if let userAgent, !userAgent.isEmpty {
            return "\(base) \(userAgent)"
        }
        return base
    }

    private func handleResponse(data: Data, response: HTTPURLResponse) throws -> Any? {
        let status = response.statusCode
        let parsed: Any?
        if data.isEmpty {
            parsed = nil
        } else {
            parsed = try? JSONSerialization.jsonObject(with: data, options: [])
        }

        if status >= 400 {
            throw buildError(status: status, parsed: parsed, response: response)
        }

        if let dict = parsed as? [String: Any], let envelopeData = dict["data"] {
            return envelopeData
        }
        return parsed
    }

    private func buildError(status: Int, parsed: Any?, response: HTTPURLResponse) -> CryptohopperError {
        let body = parsed as? [String: Any] ?? [:]
        let message = (body["message"] as? String) ?? "Request failed (\(status))"
        var serverCode: Int?
        if let code = body["code"] as? Int, code > 0 {
            serverCode = code
        }
        let ipAddress = body["ip_address"] as? String
        let retryAfter = parseRetryAfter(response.value(forHTTPHeaderField: "Retry-After"))

        return CryptohopperError(
            code: defaultCode(for: status),
            message: message,
            status: status,
            serverCode: serverCode,
            ipAddress: ipAddress,
            retryAfterMs: retryAfter
        )
    }

    private func defaultCode(for status: Int) -> CryptohopperError.Code {
        switch status {
        case 400, 422: return .validationError
        case 401: return .unauthorized
        case 402: return .deviceUnauthorized
        case 403: return .forbidden
        case 404: return .notFound
        case 409: return .conflict
        case 429: return .rateLimited
        case 503: return .serviceUnavailable
        case 500..<600: return .serverError
        default: return .unknown
        }
    }

    private func parseRetryAfter(_ header: String?) -> Int? {
        guard let header, !header.isEmpty else { return nil }
        if let seconds = Double(header) {
            if seconds < 0 { return nil }
            return Int((seconds * 1000).rounded())
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        guard let date = formatter.date(from: header) else { return nil }
        let delta = Int(date.timeIntervalSinceNow * 1000)
        return delta < 0 ? 0 : delta
    }
}

private extension String {
    func trimmingTrailingSlashes() -> String {
        var s = self
        while s.hasSuffix("/") {
            s.removeLast()
        }
        return s
    }
}
