import Foundation

/// A cache backed by UserDefaults that persists RemoteConfig as JSON.
public final class UserDefaultsConfigCache: ConfigCaching, @unchecked Sendable {
    private let defaults: UserDefaults
    private let configKey: String
    private let dateKey: String
    private let lock = NSLock()

    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    public init(
        defaults: UserDefaults = .standard,
        namespace: String = "com.remoteconfigkit"
    ) {
        self.defaults = defaults
        self.configKey = "\(namespace).config"
        self.dateKey = "\(namespace).lastCachedDate"
    }

    public func save(_ config: RemoteConfig) throws {
        let data = try encoder.encode(config)
        lock.lock()
        defer { lock.unlock() }
        defaults.set(data, forKey: configKey)
        defaults.set(Date(), forKey: dateKey)
    }

    public func load() throws -> RemoteConfig? {
        lock.lock()
        defer { lock.unlock() }
        guard let data = defaults.data(forKey: configKey) else { return nil }
        return try decoder.decode(RemoteConfig.self, from: data)
    }

    public func clear() throws {
        lock.lock()
        defer { lock.unlock() }
        defaults.removeObject(forKey: configKey)
        defaults.removeObject(forKey: dateKey)
    }

    public var lastCachedDate: Date? {
        lock.lock()
        defer { lock.unlock() }
        return defaults.object(forKey: dateKey) as? Date
    }
}
