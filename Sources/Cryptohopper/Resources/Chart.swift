import Foundation

/// `client.chart` — saved chart layouts + shared chart links.
public struct ChartResource {
    let transport: Transport

    public func list() async throws -> Any? {
        try await transport.request(method: "GET", path: "/chart/list")
    }

    public func get(_ chartId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/chart/get", query: ["chart_id": chartId])
    }

    public func save(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/chart/save", body: data)
    }

    public func delete(_ chartId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/chart/delete", body: ["chart_id": chartId])
    }

    public func shareSave(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/chart/share-save", body: data)
    }

    public func shareGet(_ shareId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/chart/share-get", query: ["share_id": shareId])
    }
}
