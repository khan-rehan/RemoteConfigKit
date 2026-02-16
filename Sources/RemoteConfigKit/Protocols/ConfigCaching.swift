import Foundation

/// A cache that persists remote configuration locally.
public protocol ConfigCaching: Sendable {
    /// Saves a config snapshot to the cache.
    func save(_ config: RemoteConfig) throws

    /// Loads the most recently cached config, if any.
    func load() throws -> RemoteConfig?

    /// Clears all cached configuration data.
    func clear() throws

    /// The date when the config was last cached, if available.
    var lastCachedDate: Date? { get }
}
