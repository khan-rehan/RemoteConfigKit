import Foundation

/// An A/B experiment definition with weighted variants.
public struct Experiment: Codable, Hashable, Sendable {

    /// A single variant within an experiment.
    public struct Variant: Codable, Hashable, Sendable {
        public let name: String
        public let weight: Double
        public let flagOverrides: [String: FlagValue]

        public init(name: String, weight: Double, flagOverrides: [String: FlagValue] = [:]) {
            self.name = name
            self.weight = weight
            self.flagOverrides = flagOverrides
        }
    }

    public let key: String
    public let salt: String
    public let variants: [Variant]

    public init(key: String, salt: String = "", variants: [Variant]) {
        self.key = key
        self.salt = salt
        self.variants = variants
    }

    /// The total weight across all variants.
    public var totalWeight: Double {
        variants.reduce(0) { $0 + $1.weight }
    }
}
