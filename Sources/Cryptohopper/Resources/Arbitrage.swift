import Foundation

/// `client.arbitrage` — exchange + market arbitrage + shared backlog.
public struct ArbitrageResource {
    let transport: Transport

    // MARK: - Cross-exchange arbitrage

    public func exchangeStart(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/arbitrage/exchange", body: data)
    }

    public func exchangeCancel(_ data: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/arbitrage/cancel", body: data)
    }

    public func exchangeResults(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/arbitrage/results", query: params.isEmpty ? nil : params)
    }

    public func exchangeHistory(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/arbitrage/history", query: params.isEmpty ? nil : params)
    }

    public func exchangeTotal() async throws -> Any? {
        try await transport.request(method: "GET", path: "/arbitrage/total")
    }

    public func exchangeResetTotal() async throws -> Any? {
        try await transport.request(method: "POST", path: "/arbitrage/resettotal", body: [:])
    }

    // MARK: - Intra-exchange market arbitrage

    public func marketStart(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/arbitrage/market", body: data)
    }

    public func marketCancel(_ data: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/arbitrage/market-cancel", body: data)
    }

    public func marketResult(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/arbitrage/market-result", query: params.isEmpty ? nil : params)
    }

    public func marketHistory(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/arbitrage/market-history", query: params.isEmpty ? nil : params)
    }

    // MARK: - Backlog (shared)

    public func backlogs(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/arbitrage/get-backlogs", query: params.isEmpty ? nil : params)
    }

    public func backlog(_ backlogId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/arbitrage/get-backlog", query: ["backlog_id": backlogId])
    }

    public func deleteBacklog(_ backlogId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/arbitrage/delete-backlog", body: ["backlog_id": backlogId])
    }
}
