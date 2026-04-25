import Foundation

/// `client.app` — mobile app store receipts + in-app purchases.
public struct AppResource {
    let transport: Transport

    public func receipt(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/app/receipt", body: data)
    }

    public func inAppPurchase(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/app/in_app_purchase", body: data)
    }
}
