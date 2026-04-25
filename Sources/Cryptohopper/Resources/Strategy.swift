import Foundation

/// `client.strategy` — user-defined trading strategies.
public struct StrategyResource {
    let transport: Transport

    public func list() async throws -> Any? {
        try await transport.request(method: "GET", path: "/strategy/strategies")
    }

    public func get(_ strategyId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/strategy/get", query: ["strategy_id": strategyId])
    }

    public func create(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/strategy/create", body: data)
    }

    public func update(_ strategyId: String, _ data: [String: Any]) async throws -> Any? {
        var body = data
        body["strategy_id"] = strategyId
        return try await transport.request(method: "POST", path: "/strategy/edit", body: body)
    }

    public func delete(_ strategyId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/strategy/delete", body: ["strategy_id": strategyId])
    }
}
