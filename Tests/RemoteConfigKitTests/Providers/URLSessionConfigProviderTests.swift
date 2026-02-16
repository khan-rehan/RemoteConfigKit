import XCTest
@testable import RemoteConfigKit

// MARK: - Mock URL Protocol

final class MockURLProtocol: URLProtocol {
    nonisolated(unsafe) static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = MockURLProtocol.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

// MARK: - Tests

final class URLSessionConfigProviderTests: XCTestCase {

    private var session: URLSession!
    private let testURL = URL(string: "https://api.example.com/config")!

    override func setUp() {
        super.setUp()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        session = URLSession(configuration: config)
    }

    override func tearDown() {
        MockURLProtocol.requestHandler = nil
        super.tearDown()
    }

    func testSuccessfulFetch() async throws {
        let entries = [
            ConfigEntry(key: "flag", value: .bool(true))
        ]
        let config = RemoteConfig(entries: entries)
        let encoder = JSONEncoder()
        let data = try encoder.encode(config)

        MockURLProtocol.requestHandler = { request in
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Accept"), "application/json")
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200,
                httpVersion: nil, headerFields: nil
            )!
            return (response, data)
        }

        let provider = URLSessionConfigProvider(url: testURL, session: session)
        let result = try await provider.fetchConfig()

        XCTAssertEqual(result.boolValue(forKey: "flag"), true)
    }

    func testAPIKeyIncludedInHeader() async throws {
        let config = RemoteConfig(entries: [])
        let data = try JSONEncoder().encode(config)

        MockURLProtocol.requestHandler = { request in
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-key-123")
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200,
                httpVersion: nil, headerFields: nil
            )!
            return (response, data)
        }

        let provider = URLSessionConfigProvider(url: testURL, session: session, apiKey: "test-key-123")
        _ = try await provider.fetchConfig()
    }

    func testServerErrorThrowsInvalidResponse() async {
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 500,
                httpVersion: nil, headerFields: nil
            )!
            return (response, Data())
        }

        let provider = URLSessionConfigProvider(url: testURL, session: session)

        do {
            _ = try await provider.fetchConfig()
            XCTFail("Expected error")
        } catch let error as ConfigError {
            XCTAssertEqual(error, .invalidResponse(statusCode: 500))
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func testInvalidJSONThrowsDecodingError() async {
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200,
                httpVersion: nil, headerFields: nil
            )!
            return (response, Data("not json".utf8))
        }

        let provider = URLSessionConfigProvider(url: testURL, session: session)

        do {
            _ = try await provider.fetchConfig()
            XCTFail("Expected error")
        } catch let error as ConfigError {
            if case .decodingFailed = error {
                // Expected.
            } else {
                XCTFail("Expected decodingFailed, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func testNetworkErrorThrowsNetworkUnavailable() async {
        MockURLProtocol.requestHandler = { _ in
            throw URLError(.notConnectedToInternet)
        }

        let provider = URLSessionConfigProvider(url: testURL, session: session)

        do {
            _ = try await provider.fetchConfig()
            XCTFail("Expected error")
        } catch let error as ConfigError {
            XCTAssertEqual(error, .networkUnavailable)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }
}
