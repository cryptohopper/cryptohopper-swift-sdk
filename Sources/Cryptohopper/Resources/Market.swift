import Foundation

/// `client.market` — marketplace browse (public).
public struct MarketResource {
    let transport: Transport

    public func signals(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/market/signals", query: params.isEmpty ? nil : params)
    }

    public func signal(_ signalId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/market/signal", query: ["signal_id": signalId])
    }

    public func items(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/market/marketitems", query: params.isEmpty ? nil : params)
    }

    public func item(_ itemId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/market/marketitem", query: ["item_id": itemId])
    }

    public func homepage() async throws -> Any? {
        try await transport.request(method: "GET", path: "/market/homepage")
    }
}
