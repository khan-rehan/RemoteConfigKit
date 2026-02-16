import Foundation

/// Assigns a user to a specific variant within an experiment.
public protocol ExperimentAssigning: Sendable {
    /// Determines which variant the given user should see for the given experiment.
    func assignVariant(userId: String, experiment: Experiment) -> Experiment.Variant
}
