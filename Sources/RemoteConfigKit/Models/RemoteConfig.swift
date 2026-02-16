import Foundation

/// An aggregate snapshot of all configuration entries, providing typed accessors.
public struct RemoteConfig: Codable, Sendable {
    private var entries: [String: ConfigEntry]

    public var allEntries: [ConfigEntry] {
        Array(entries.values)
    }

    public init(entries: [ConfigEntry] = []) {
        self.entries = Dictionary(uniqueKeysWithValues: entries.map { ($0.key, $0) })
    }

    // MARK: - Typed Accessors

    public func value(forKey key: String) -> FlagValue? {
        entries[key]?.value
    }

    public func entry(forKey key: String) -> ConfigEntry? {
        entries[key]
    }

    public func boolValue(forKey key: String, default defaultValue: Bool = false) -> Bool {
        entries[key]?.value.boolValue ?? defaultValue
    }

    public func stringValue(forKey key: String, default defaultValue: String = "") -> String {
        entries[key]?.value.stringValue ?? defaultValue
    }

    public func intValue(forKey key: String, default defaultValue: Int = 0) -> Int {
        entries[key]?.value.intValue ?? defaultValue
    }

    public func doubleValue(forKey key: String, default defaultValue: Double = 0.0) -> Double {
        entries[key]?.value.doubleValue ?? defaultValue
    }

    // MARK: - Merging

    /// Returns a new config by merging the other config's entries on top of this one.
    /// Entries from `other` overwrite entries with the same key.
    public func merging(with other: RemoteConfig) -> RemoteConfig {
        var merged = self.entries
        for (key, entry) in other.entries {
            merged[key] = entry
        }
        var result = RemoteConfig()
        result.entries = merged
        return result
    }
}
