import Foundation

/// `client.webhooks` — developer webhook registration.
/// Maps to the server's `/api/webhook_*` endpoints; named for clarity.
public struct WebhooksResource {
    let transport: Transport

    public func create(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/api/webhook_create", body: data)
    }

    public func delete(_ webhookId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/api/webhook_delete", body: ["webhook_id": webhookId])
    }
}
