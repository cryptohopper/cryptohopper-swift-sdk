import Foundation

/// `client.signals` — signal-provider analytics. Distinct from the
/// marketplace browse at `client.market.signals`.
public struct SignalsResource {
    let transport: Transport

    public func list(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/signals/signals", query: params.isEmpty ? nil : params)
    }

    public func performance(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/signals/performance", query: params.isEmpty ? nil : params)
    }

    public func stats() async throws -> Any? {
        try await transport.request(method: "GET", path: "/signals/stats")
    }

    public func distribution() async throws -> Any? {
        try await transport.request(method: "GET", path: "/signals/distribution")
    }

    public func chartData(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/signals/chartdata", query: params.isEmpty ? nil : params)
    }
}
