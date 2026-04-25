import XCTest
@testable import Cryptohopper

final class RetryTests: XCTestCase {
    func testRetriesOn429AndSucceeds() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(status: 429, headers: ["Retry-After": "0"], body: "{\"message\":\"slow\"}")
        mock.enqueue(status: 429, headers: ["Retry-After": "0"], body: "{\"message\":\"slow\"}")
        mock.enqueue(status: 200, body: "{\"data\":{\"ok\":true}}")
        let client = try Client(apiKey: "test-token", maxRetries: 3, httpClient: mock)

        let result = try await client.user.get() as? [String: Any]
        XCTAssertEqual(result?["ok"] as? Bool, true)
        XCTAssertEqual(mock.requests.count, 3)
    }

    func testStopsRetryingAfterMaxRetriesExceeded() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(status: 429, headers: ["Retry-After": "0"], body: "{\"message\":\"slow\"}")
        mock.enqueue(status: 429, headers: ["Retry-After": "0"], body: "{\"message\":\"slow\"}")
        let client = try Client(apiKey: "test-token", maxRetries: 1, httpClient: mock)

        do {
            _ = try await client.user.get()
            XCTFail("expected throw")
        } catch let err as CryptohopperError {
            XCTAssertEqual(err.code, .rateLimited)
            XCTAssertEqual(mock.requests.count, 2)
        }
    }

    func testZeroRetriesDisablesBackoff() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(status: 429, headers: ["Retry-After": "0"], body: "{\"message\":\"slow\"}")
        let client = try Client(apiKey: "test-token", maxRetries: 0, httpClient: mock)

        do {
            _ = try await client.user.get()
            XCTFail("expected throw")
        } catch let err as CryptohopperError {
            XCTAssertEqual(err.code, .rateLimited)
            XCTAssertEqual(mock.requests.count, 1)
        }
    }
}
