import XCTest
@testable import Cryptohopper

final class ClientTests: XCTestCase {
    func testRejectsEmptyAPIKey() {
        XCTAssertThrowsError(try Client(apiKey: "")) { error in
            guard let err = error as? CryptohopperError else {
                XCTFail("expected CryptohopperError, got \(error)")
                return
            }
            XCTAssertEqual(err.code, .validationError)
        }
    }

    func testSendsAccessTokenAndUserAgent() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(body: "{\"data\":{\"id\":1}}")
        let client = try Client(apiKey: "test-token", httpClient: mock)

        _ = try await client.user.get()

        let req = mock.lastRequest!
        XCTAssertEqual(req.value(forHTTPHeaderField: "access-token"), "test-token")
        XCTAssertNil(req.value(forHTTPHeaderField: "Authorization"), "Cryptohopper v1 uses access-token, not Authorization: Bearer")
        XCTAssertTrue(req.value(forHTTPHeaderField: "User-Agent")!.hasPrefix("cryptohopper-sdk-swift/\(sdkVersion)"))
        XCTAssertEqual(req.value(forHTTPHeaderField: "Accept"), "application/json")
        XCTAssertNil(req.value(forHTTPHeaderField: "x-api-app-key"))
    }

    func testIncludesAppKeyHeaderWhenConfigured() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(body: "{\"data\":{}}")
        let client = try Client(apiKey: "tok", appKey: "my-client-id", httpClient: mock)

        _ = try await client.user.get()

        XCTAssertEqual(mock.lastRequest?.value(forHTTPHeaderField: "x-api-app-key"), "my-client-id")
    }

    func testUnwrapsDataEnvelope() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(body: "{\"data\":{\"id\":42,\"name\":\"bot\"}}")
        let client = try Client(apiKey: "test-token", httpClient: mock)

        let result = try await client.user.get() as? [String: Any]
        XCTAssertEqual(result?["id"] as? Int, 42)
        XCTAssertEqual(result?["name"] as? String, "bot")
    }

    func testReturnsParsedJSONWhenNoEnvelope() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(body: "[1,2,3]")
        let client = try Client(apiKey: "test-token", httpClient: mock)

        let result = try await client.exchange.exchanges() as? [Int]
        XCTAssertEqual(result, [1, 2, 3])
    }

    func testBuildsQueryStringFromParams() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(body: "{\"data\":[]}")
        let client = try Client(apiKey: "test-token", httpClient: mock)

        _ = try await client.exchange.ticker(exchange: "binance", market: "BTC/USDT")

        let url = mock.lastRequest!.url!
        XCTAssertTrue(url.path.hasSuffix("/exchange/ticker"))
        XCTAssertTrue(url.query!.contains("exchange=binance"))
        XCTAssertTrue(url.query!.contains("market=BTC"))
    }

    func testPostBodyIsJSONEncoded() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(body: "{\"data\":{\"ok\":true}}")
        let client = try Client(apiKey: "test-token", httpClient: mock)

        _ = try await client.hoppers.create(["name": "test-bot", "exchange": "binance"])

        let req = mock.lastRequest!
        XCTAssertEqual(req.httpMethod, "POST")
        XCTAssertEqual(req.value(forHTTPHeaderField: "Content-Type"), "application/json")
        let body = mock.bodyJSON(of: req)!
        XCTAssertEqual(body["name"] as? String, "test-bot")
        XCTAssertEqual(body["exchange"] as? String, "binance")
    }
}
