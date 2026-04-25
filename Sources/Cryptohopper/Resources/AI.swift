import Foundation

/// `client.ai` — AI credits + LLM analysis.
public struct AIResource {
    let transport: Transport

    public func list(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/ai/list", query: params.isEmpty ? nil : params)
    }

    public func get(_ id: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/ai/get", query: ["id": id])
    }

    public func availableModels() async throws -> Any? {
        try await transport.request(method: "GET", path: "/ai/availablemodels")
    }

    // MARK: - Credits

    public func getCredits() async throws -> Any? {
        try await transport.request(method: "GET", path: "/ai/getaicredits")
    }

    public func creditInvoices(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/ai/aicreditinvoices", query: params.isEmpty ? nil : params)
    }

    public func creditTransactions(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/ai/aicredittransactions", query: params.isEmpty ? nil : params)
    }

    public func buyCredits(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/ai/buyaicredits", body: data)
    }

    // MARK: - LLM analysis

    public func llmAnalyzeOptions() async throws -> Any? {
        try await transport.request(method: "GET", path: "/ai/aillmanalyzeoptions")
    }

    public func llmAnalyze(_ data: [String: Any]) async throws -> Any? {
        try await transport.request(method: "POST", path: "/ai/doaillmanalyze", body: data)
    }

    public func llmAnalyzeResults(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/ai/aillmanalyzeresults", query: params.isEmpty ? nil : params)
    }

    public func llmResults(params: [String: Any] = [:]) async throws -> Any? {
        try await transport.request(method: "GET", path: "/ai/aillmresults", query: params.isEmpty ? nil : params)
    }
}
