import Foundation

/// `client.backtest` — run and inspect backtests.
public struct BacktestResource {
    let transport: Transport

    public func create(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/backtest/new", body: data)
    }

    public func get(_ backtestId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/backtest/get", query: ["backtest_id": backtestId])
    }

    public func list(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/backtest/list", query: params.isEmpty ? nil : params)
    }

    public func cancel(_ backtestId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/backtest/cancel", body: ["backtest_id": backtestId])
    }

    public func restart(_ backtestId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/backtest/restart", body: ["backtest_id": backtestId])
    }

    public func limits() async throws -> Any? {
        try await transport.request(method: "GET", path: "/backtest/limits")
    }
}
