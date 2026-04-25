import XCTest
@testable import Cryptohopper

final class ErrorsTests: XCTestCase {
    private func assertCode(_ status: Int, _ expected: CryptohopperError.Code) async throws {
        let mock = MockHTTPClient()
        mock.enqueue(status: status, body: "{\"code\":0,\"message\":\"bad\"}")
        let client = try Client(apiKey: "test-token", maxRetries: 0, httpClient: mock)

        do {
            _ = try await client.user.get()
            XCTFail("expected throw for status \(status)")
        } catch let err as CryptohopperError {
            XCTAssertEqual(err.code, expected, "status \(status)")
            XCTAssertEqual(err.status, status)
            XCTAssertEqual(err.message, "bad")
        }
    }

    func testStatusToCodeMapping() async throws {
        try await assertCode(400, .validationError)
        try await assertCode(401, .unauthorized)
        try await assertCode(402, .deviceUnauthorized)
        try await assertCode(403, .forbidden)
        try await assertCode(404, .notFound)
        try await assertCode(409, .conflict)
        try await assertCode(422, .validationError)
        try await assertCode(429, .rateLimited)
        try await assertCode(500, .serverError)
        try await assertCode(503, .serviceUnavailable)
        try await assertCode(418, .unknown)
    }

    func testExposesServerCodeAndIPAddress() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(status: 403, body: "{\"code\":4210,\"message\":\"ip not allowed\",\"ip_address\":\"203.0.113.5\"}")
        let client = try Client(apiKey: "test-token", maxRetries: 0, httpClient: mock)

        do {
            _ = try await client.hoppers.list()
            XCTFail("expected throw")
        } catch let err as CryptohopperError {
            XCTAssertEqual(err.code, .forbidden)
            XCTAssertEqual(err.serverCode, 4210)
            XCTAssertEqual(err.ipAddress, "203.0.113.5")
        }
    }

    func testParsesRetryAfterNumericSeconds() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(status: 429, headers: ["Retry-After": "2"], body: "{\"message\":\"slow\"}")
        let client = try Client(apiKey: "test-token", maxRetries: 0, httpClient: mock)

        do {
            _ = try await client.user.get()
            XCTFail("expected throw")
        } catch let err as CryptohopperError {
            XCTAssertEqual(err.code, .rateLimited)
            XCTAssertEqual(err.retryAfterMs, 2000)
        }
    }

    func testHandlesUnparseableBodyGracefully() async throws {
        let mock = MockHTTPClient()
        mock.enqueue(status: 500, body: "not-json")
        let client = try Client(apiKey: "test-token", maxRetries: 0, httpClient: mock)

        do {
            _ = try await client.user.get()
            XCTFail("expected throw")
        } catch let err as CryptohopperError {
            XCTAssertEqual(err.code, .serverError)
            XCTAssertEqual(err.status, 500)
        }
    }
}
