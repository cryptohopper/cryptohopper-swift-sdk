import Foundation

/// `client.template` — bot templates (reusable hopper configurations).
public struct TemplateResource {
    let transport: Transport

    public func list() async throws -> Any? {
        try await transport.request(method: "GET", path: "/template/templates")
    }

    public func get(_ templateId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/template/get", query: ["template_id": templateId])
    }

    public func basic(_ templateId: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/template/basic", query: ["template_id": templateId])
    }

    public func save(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/template/save-template", body: data)
    }

    public func update(_ templateId: String, _ data: [String: Any]) async throws -> Any? {
        var body = data
        body["template_id"] = templateId
        return try await transport.request(method: "POST", path: "/template/update", body: body)
    }

    public func load(templateId: String, hopperId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/template/load", body: [
            "template_id": templateId,
            "hopper_id": hopperId,
        ])
    }

    public func delete(_ templateId: String) async throws -> Any? {
        try await transport.request(method: "POST", path: "/template/delete", body: ["template_id": templateId])
    }
}
