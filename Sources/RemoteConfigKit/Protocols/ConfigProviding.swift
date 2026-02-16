import Combine
import Foundation

/// A provider that fetches remote configuration data.
public protocol ConfigProviding: Sendable {
    /// Fetches the current remote configuration.
    func fetchConfig() async throws -> RemoteConfig

    /// A Combine publisher that fetches the config. Default implementation bridges from async.
    func fetchConfigPublisher() -> AnyPublisher<RemoteConfig, Error>
}

// MARK: - Default Combine Bridge

extension ConfigProviding {
    public func fetchConfigPublisher() -> AnyPublisher<RemoteConfig, Error> {
        Future { promise in
            Task {
                do {
                    let config = try await self.fetchConfig()
                    promise(.success(config))
                } catch {
                    promise(.failure(error))
                }
            }
        }
        .eraseToAnyPublisher()
    }
}
