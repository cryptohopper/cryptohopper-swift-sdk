import Foundation

/// `client.subscription` — plans, per-hopper state, credits, billing.
public struct SubscriptionResource {
    let transport: Transport

    public func hopper(_ hopperId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/subscription/hopper", query: ["hopper_id": hopperId])
    }

    public func get() async throws -> Any? {
        try await transport.request(method: "GET", path: "/subscription/get")
    }

    public func plans() async throws -> Any? {
        try await transport.request(method: "GET", path: "/subscription/plans")
    }

    public func remap(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/subscription/remap", body: data)
    }

    public func assign(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/subscription/assign", body: data)
    }

    public func getCredits() async throws -> Any? {
        try await transport.request(method: "GET", path: "/subscription/getcredits")
    }

    public func orderSub(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/subscription/ordersub", body: data)
    }

    public func stopSubscription(_ data: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/subscription/stopsubscription", body: data)
    }
}
