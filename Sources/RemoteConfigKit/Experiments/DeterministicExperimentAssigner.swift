import CryptoKit
import Foundation

/// Assigns users to experiment variants deterministically using SHA256 hashing.
/// The same userId + experimentKey + salt always produces the same variant.
public struct DeterministicExperimentAssigner: ExperimentAssigning, Sendable {

    public init() {}

    public func assignVariant(userId: String, experiment: Experiment) -> Experiment.Variant {
        guard !experiment.variants.isEmpty else {
            fatalError("Experiment '\(experiment.key)' has no variants.")
        }

        let hashInput = "\(userId)\(experiment.key)\(experiment.salt)"
        let hash = SHA256.hash(data: Data(hashInput.utf8))

        // Use the first 8 bytes of the hash to get a UInt64, then normalize to [0, 1).
        let hashBytes = Array(hash)
        let value = hashBytes.prefix(8).enumerated().reduce(UInt64(0)) { result, pair in
            result | (UInt64(pair.element) << (pair.offset * 8))
        }
        let normalized = Double(value) / Double(UInt64.max)

        // Cumulative weight bucketing.
        let totalWeight = experiment.totalWeight
        guard totalWeight > 0 else {
            return experiment.variants[0]
        }

        var cumulative = 0.0
        for variant in experiment.variants {
            cumulative += variant.weight / totalWeight
            if normalized < cumulative {
                return variant
            }
        }

        // Fallback to last variant (floating-point edge case).
        return experiment.variants[experiment.variants.count - 1]
    }
}
