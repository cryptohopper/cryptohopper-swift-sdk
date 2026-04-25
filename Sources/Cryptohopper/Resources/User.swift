import Foundation

/// `client.user` — authenticated user profile.
public struct UserResource {
    let transport: Transport

    public func get() async throws -> Any? {
        try await transport.request(method: "GET", path: "/user/get")
    }
}
