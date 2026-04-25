import Foundation

/// `client.exchange` — public market data (no auth required for most endpoints).
public struct ExchangeResource {
    let transport: Transport

    public func ticker(exchange: String, market: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/exchange/ticker", query: [
            "exchange": exchange,
            "market": market,
        ])
    }

    public func candles(
        exchange: String,
        market: String,
        timeframe: String,
        from: Int? = nil,
        to: Int? = nil
    ) async throws -> Any? {
        var query: [String: Any] = [
            "exchange": exchange,
            "market": market,
            "timeframe": timeframe,
        ]
        if let from { query["from"] = from }
        if let to { query["to"] = to }
        return try await transport.request(method: "GET", path: "/exchange/candle", query: query)
    }

    public func orderbook(exchange: String, market: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/exchange/orderbook", query: [
            "exchange": exchange,
            "market": market,
        ])
    }

    public func markets(_ exchange: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/exchange/markets", query: ["exchange": exchange])
    }

    public func currencies(_ exchange: String) async throws -> Any? {
        try await transport.request(method: "GET", path: "/exchange/currencies", query: ["exchange": exchange])
    }

    public func exchanges() async throws -> Any? {
        try await transport.request(method: "GET", path: "/exchange/exchanges")
    }

    public func forexRates() async throws -> Any? {
        try await transport.request(method: "GET", path: "/exchange/forex-rates")
    }
}
