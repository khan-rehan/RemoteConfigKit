import Foundation

/// A single configuration entry consisting of a key, value, and optional experiment metadata.
public struct ConfigEntry: Codable, Hashable, Sendable {

    /// Metadata linking this entry to an experiment variant.
    public struct Metadata: Codable, Hashable, Sendable {
        public let experimentKey: String?
        public let variant: String?

        public init(experimentKey: String? = nil, variant: String? = nil) {
            self.experimentKey = experimentKey
            self.variant = variant
        }
    }

    public let key: String
    public let value: FlagValue
    public let metadata: Metadata

    public init(key: String, value: FlagValue, metadata: Metadata = Metadata()) {
        self.key = key
        self.value = value
        self.metadata = metadata
    }
}
