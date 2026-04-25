import Foundation

/// `client.marketmaker` — market-maker bot ops + market-trend overrides + backlog.
public struct MarketMakerResource {
    let transport: Transport

    public func get(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/marketmaker/get", query: params.isEmpty ? nil : params)
    }

    public func cancel(_ data: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/marketmaker/cancel", body: data)
    }

    public func history(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/marketmaker/history", query: params.isEmpty ? nil : params)
    }

    // MARK: - Market-trend overrides

    public func getMarketTrend(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/marketmaker/get-market-trend", query: params.isEmpty ? nil : params)
    }

    public func setMarketTrend(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/marketmaker/set-market-trend", body: data)
    }

    public func deleteMarketTrend(_ data: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/marketmaker/delete-market-trend", body: data)
    }

    // MARK: - Backlog

    public func backlogs(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/marketmaker/get-backlogs", query: params.isEmpty ? nil : params)
    }

    public func backlog(_ backlogId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/marketmaker/get-backlog", query: ["backlog_id": backlogId])
    }

    public func deleteBacklog(_ backlogId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/marketmaker/delete-backlog", body: ["backlog_id": backlogId])
    }
}
