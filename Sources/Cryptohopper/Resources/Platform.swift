import Foundation

/// `client.platform` — marketing / i18n / discovery reads (all public).
public struct PlatformResource {
    let transport: Transport

    public func latestBlog(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/platform/latestblog", query: params.isEmpty ? nil : params)
    }

    public func documentation(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/platform/documentation", query: params.isEmpty ? nil : params)
    }

    public func promoBar() async throws -> Any? {
        try await transport.request(method: "GET", path: "/platform/promobar")
    }

    public func searchDocumentation(_ query: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/platform/searchdocumentation", query: ["q": query])
    }

    public func countries() async throws -> Any? {
        try await transport.request(method: "GET", path: "/platform/countries")
    }

    public func countryAllowlist() async throws -> Any? {
        try await transport.request(method: "GET", path: "/platform/countryallowlist")
    }

    public func ipCountry() async throws -> Any? {
        try await transport.request(method: "GET", path: "/platform/ipcountry")
    }

    public func languages() async throws -> Any? {
        try await transport.request(method: "GET", path: "/platform/languages")
    }

    public func botTypes() async throws -> Any? {
        try await transport.request(method: "GET", path: "/platform/bottypes")
    }
}
