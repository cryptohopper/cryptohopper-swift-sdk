import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import Cryptohopper

/// In-memory queue of canned responses, drained one per call. Records every
/// inbound request so assertions can introspect URL, method, headers, body.
final class MockHTTPClient: HTTPClient, @unchecked Sendable {
    enum Outcome {
        case response(status: Int, headers: [String: String], body: String)
        case throwsError(Error)
    }

    private let lock = NSLock()
    private var queue: [Outcome] = []
    private(set) var requests: [URLRequest] = []

    func enqueue(status: Int = 200, headers: [String: String] = [:], body: String = "{\"data\":{}}") {
        lock.lock(); defer { lock.unlock() }
        queue.append(.response(status: status, headers: headers, body: body))
    }

    func enqueueError(_ error: Error) {
        lock.lock(); defer { lock.unlock() }
        queue.append(.throwsError(error))
    }

    var lastRequest: URLRequest? {
        lock.lock(); defer { lock.unlock() }
        return requests.last
    }

    func bodyJSON(of request: URLRequest) -> [String: Any]? {
        guard let body = request.httpBody, !body.isEmpty else { return nil }
        return try? JSONSerialization.jsonObject(with: body) as? [String: Any]
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        lock.lock()
        requests.append(request)
        guard !queue.isEmpty else {
            lock.unlock()
            throw CryptohopperError(code: .unknown, message: "MockHTTPClient: no response queued", status: 0)
        }
        let outcome = queue.removeFirst()
        lock.unlock()

        switch outcome {
        case .throwsError(let err):
            throw err
        case .response(let status, let headers, let body):
            let url = request.url ?? URL(string: "https://example.com")!
            let response = HTTPURLResponse(
                url: url,
                statusCode: status,
                httpVersion: "HTTP/1.1",
                headerFields: headers
            )!
            return (Data(body.utf8), response)
        }
    }
}
