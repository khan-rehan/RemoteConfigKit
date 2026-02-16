import Foundation
@testable import RemoteConfigKit

final class MockExperimentAssigner: ExperimentAssigning, @unchecked Sendable {
    var assignedVariant: Experiment.Variant?
    var assignCallCount = 0

    func assignVariant(userId: String, experiment: Experiment) -> Experiment.Variant {
        assignCallCount += 1
        return assignedVariant ?? experiment.variants[0]
    }
}
