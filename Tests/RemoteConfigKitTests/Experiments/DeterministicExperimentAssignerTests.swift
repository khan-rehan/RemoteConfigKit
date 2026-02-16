import XCTest
@testable import RemoteConfigKit

final class DeterministicExperimentAssignerTests: XCTestCase {

    private let assigner = DeterministicExperimentAssigner()

    private let experiment = Experiment(
        key: "test_experiment",
        salt: "salt123",
        variants: [
            Experiment.Variant(name: "control", weight: 50),
            Experiment.Variant(name: "treatment", weight: 50),
        ]
    )

    // MARK: - Determinism

    func testSameInputProducesSameVariant() {
        let variant1 = assigner.assignVariant(userId: "user_42", experiment: experiment)
        let variant2 = assigner.assignVariant(userId: "user_42", experiment: experiment)

        XCTAssertEqual(variant1.name, variant2.name)
    }

    func testDifferentUsersCanGetDifferentVariants() {
        // With enough users, both variants should appear.
        var variantNames: Set<String> = []
        for i in 0..<100 {
            let variant = assigner.assignVariant(userId: "user_\(i)", experiment: experiment)
            variantNames.insert(variant.name)
        }

        XCTAssertTrue(variantNames.contains("control"))
        XCTAssertTrue(variantNames.contains("treatment"))
    }

    func testDifferentSaltsProduceDifferentAssignments() {
        let experiment2 = Experiment(
            key: "test_experiment",
            salt: "different_salt",
            variants: experiment.variants
        )

        // Over many users, at least one should differ.
        var anyDifference = false
        for i in 0..<100 {
            let v1 = assigner.assignVariant(userId: "user_\(i)", experiment: experiment)
            let v2 = assigner.assignVariant(userId: "user_\(i)", experiment: experiment2)
            if v1.name != v2.name {
                anyDifference = true
                break
            }
        }

        XCTAssertTrue(anyDifference)
    }

    // MARK: - Weight Distribution

    func testWeightDistributionApproximatelyCorrect() {
        let weightedExperiment = Experiment(
            key: "weighted_exp",
            salt: "ws",
            variants: [
                Experiment.Variant(name: "A", weight: 70),
                Experiment.Variant(name: "B", weight: 30),
            ]
        )

        var counts: [String: Int] = ["A": 0, "B": 0]
        let totalUsers = 10_000

        for i in 0..<totalUsers {
            let variant = assigner.assignVariant(userId: "user_\(i)", experiment: weightedExperiment)
            counts[variant.name, default: 0] += 1
        }

        let ratioA = Double(counts["A"]!) / Double(totalUsers)

        // Expect ~70% for A, with some tolerance.
        XCTAssertGreaterThan(ratioA, 0.60, "Expected A to be around 70%, got \(ratioA)")
        XCTAssertLessThan(ratioA, 0.80, "Expected A to be around 70%, got \(ratioA)")
    }

    // MARK: - Edge Cases

    func testSingleVariantAlwaysAssigned() {
        let singleVariant = Experiment(
            key: "single",
            variants: [Experiment.Variant(name: "only", weight: 100)]
        )

        for i in 0..<50 {
            let variant = assigner.assignVariant(userId: "u\(i)", experiment: singleVariant)
            XCTAssertEqual(variant.name, "only")
        }
    }

    func testThreeVariants() {
        let threeWay = Experiment(
            key: "three_way",
            salt: "3w",
            variants: [
                Experiment.Variant(name: "A", weight: 33),
                Experiment.Variant(name: "B", weight: 34),
                Experiment.Variant(name: "C", weight: 33),
            ]
        )

        var names: Set<String> = []
        for i in 0..<500 {
            let variant = assigner.assignVariant(userId: "user_\(i)", experiment: threeWay)
            names.insert(variant.name)
        }

        XCTAssertEqual(names.count, 3)
    }
}
