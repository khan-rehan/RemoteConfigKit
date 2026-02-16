import Foundation

/// A config provider that fetches configuration from a REST API endpoint.
public struct URLSessionConfigProvider: ConfigProviding, Sendable {
    private let url: URL
    private let session: URLSession
    private let decoder: JSONDecoder
    private let apiKey: String?

    public init(
        url: URL,
        session: URLSession = .shared,
        decoder: JSONDecoder? = nil,
        apiKey: String? = nil
    ) {
        self.url = url
        self.session = session
        self.apiKey = apiKey

        if let decoder {
            self.decoder = decoder
        } else {
            let defaultDecoder = JSONDecoder()
            defaultDecoder.dateDecodingStrategy = .iso8601
            self.decoder = defaultDecoder
        }
    }

    public func fetchConfig() async throws -> RemoteConfig {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let apiKey {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw ConfigError.networkUnavailable
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ConfigError.invalidResponse(statusCode: -1)
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw ConfigError.invalidResponse(statusCode: httpResponse.statusCode)
        }

        do {
            return try decoder.decode(RemoteConfig.self, from: data)
        } catch {
            throw ConfigError.decodingFailed(error.localizedDescription)
        }
    }
}
