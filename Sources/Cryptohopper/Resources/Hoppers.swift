import Foundation

/// `client.hoppers` — user trading bots (CRUD, positions, orders, trade, config).
public struct HoppersResource {
    let transport: Transport

    public func list(exchange: String? = nil) async throws -> Any? {
        let query = exchange.map { ["exchange": $0] }
        return try await transport.request(method: "GET", path: "/hopper/list", query: query)
    }

    public func get(_ hopperId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/hopper/get", query: ["hopper_id": hopperId])
    }

    public func create(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/hopper/create", body: data)
    }

    public func update(_ hopperId: String, _ data: [String: Any]) async throws -> Any? {
        var body = data
        body["hopper_id"] = hopperId
        return try await transport.request(method: "POST", path: "/hopper/update", body: body)
    }

    public func delete(_ hopperId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/hopper/delete", body: ["hopper_id": hopperId])
    }

    public func positions(_ hopperId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/hopper/positions", query: ["hopper_id": hopperId])
    }

    public func position(_ hopperId: String, _ positionId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/hopper/position", query: [
            "hopper_id": hopperId,
            "position_id": positionId,
        ])
    }

    public func orders(_ hopperId: String, extra: [String: Any] = [:]) async throws -> Any? {
        var query: [String: Any] = ["hopper_id": hopperId]
        for (k, v) in extra { query[k] = v }
        return try await transport.request(method: "GET", path: "/hopper/orders", query: query)
    }

    public func buy(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/hopper/buy", body: data)
    }

    public func sell(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/hopper/sell", body: data)
    }

    public func configGet(_ hopperId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/hopper/configget", query: ["hopper_id": hopperId])
    }

    public func configUpdate(_ hopperId: String, _ config: [String: Any]) async throws -> Any? {
        var body = config
        body["hopper_id"] = hopperId
        return try await transport.request(method: "POST", path: "/hopper/configupdate", body: body)
    }

    public func configPools(_ hopperId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/hopper/configpools", query: ["hopper_id": hopperId])
    }

    public func panic(_ hopperId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/hopper/panic", body: ["hopper_id": hopperId])
    }
}
