import Foundation

/// Single error type thrown by every SDK call on non-2xx responses and on
/// network/timeout failures.
///
/// Unknown server codes pass through as `.other(String)` so callers can handle
/// new codes without waiting for an SDK update.
public struct CryptohopperError: Error, CustomStringConvertible, Equatable {
    /// Machine-readable error code from the shared SDK taxonomy.
    public let code: Code

    /// HTTP status code. Zero for transport-level failures.
    public let status: Int

    /// Human-readable error description, taken verbatim from the server when
    /// available.
    public let message: String

    /// Cryptohopper's numeric `code` field from the JSON error envelope, when
    /// present.
    public let serverCode: Int?

    /// Caller IP as the server saw it, extracted from the error envelope's
    /// `ip_address` field when the server includes it.
    public let ipAddress: String?

    /// Milliseconds to wait before retrying, parsed from the `Retry-After`
    /// header on a 429.
    public let retryAfterMs: Int?

    public init(
        code: Code,
        message: String,
        status: Int,
        serverCode: Int? = nil,
        ipAddress: String? = nil,
        retryAfterMs: Int? = nil
    ) {
        self.code = code
        self.message = message
        self.status = status
        self.serverCode = serverCode
        self.ipAddress = ipAddress
        self.retryAfterMs = retryAfterMs
    }

    public var description: String {
        var extras: [String] = []
        if let serverCode { extras.append("server_code=\(serverCode)") }
        if let ipAddress { extras.append("ip=\(ipAddress)") }
        if let retryAfterMs { extras.append("retry_after_ms=\(retryAfterMs)") }
        let extra = extras.isEmpty ? "" : " (\(extras.joined(separator: ", ")))"
        return "CryptohopperError[\(code.rawValue)/\(status)]\(extra): \(message)"
    }

    /// Stable error codes shared across every official Cryptohopper SDK.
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
        /// Server returned a code the SDK doesn't recognise yet.
        case other(String)

        /// The string representation the server uses.
        public var rawValue: String {
            switch self {
            case .validationError: return "VALIDATION_ERROR"
            case .unauthorized: return "UNAUTHORIZED"
            case .forbidden: return "FORBIDDEN"
            case .notFound: return "NOT_FOUND"
            case .conflict: return "CONFLICT"
            case .rateLimited: return "RATE_LIMITED"
            case .serverError: return "SERVER_ERROR"
            case .serviceUnavailable: return "SERVICE_UNAVAILABLE"
            case .deviceUnauthorized: return "DEVICE_UNAUTHORIZED"
            case .networkError: return "NETWORK_ERROR"
            case .timeout: return "TIMEOUT"
            case .unknown: return "UNKNOWN"
            case .other(let s): return s
            }
        }
    }
}
