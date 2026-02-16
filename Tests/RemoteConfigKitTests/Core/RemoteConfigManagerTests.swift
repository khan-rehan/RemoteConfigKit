import Combine
import XCTest
@testable import RemoteConfigKit

@MainActor
final class RemoteConfigManagerTests: XCTestCase {

    private var cache: MockConfigCache!
    private var assigner: MockExperimentAssigner!
    private var logger: MockExposureLogger!

    override func setUp() {
        super.setUp()
        cache = MockConfigCache()
        assigner = MockExperimentAssigner()
        logger = MockExposureLogger()
    }

    // MARK: - Helpers

    private func makeManager(
        provider: any ConfigProviding = MockConfigProvider(),
        experiments: [Experiment] = [],
        userId: String = "test-user"
    ) -> RemoteConfigManager {
        RemoteConfigManager(
            provider: provider,
            cache: cache,
            assigner: assigner,
            exposureLogger: logger,
            experiments: experiments,
            userId: userId
        )
    }

    // MARK: - Fetch Tests

    func testFetchUpdatesConfig() async throws {
        let entries = [ConfigEntry(key: "flag", value: .bool(true))]
        let provider = MockConfigProvider(entries: entries)
        let manager = makeManager(provider: provider)

        try await manager.fetchConfig()

        XCTAssertEqual(manager.config.boolValue(forKey: "flag"), true)
        XCTAssertFalse(manager.isLoading)
        XCTAssertNil(manager.lastError)
    }

    func testFetchCachesResult() async throws {
        let provider = MockConfigProvider(entries: [
            ConfigEntry(key: "cached_flag", value: .int(42))
        ])
        let manager = makeManager(provider: provider)

        try await manager.fetchConfig()

        XCTAssertEqual(cache.saveCallCount, 1)
        let loaded = try cache.load()
        XCTAssertEqual(loaded?.intValue(forKey: "cached_flag"), 42)
    }

    func testLoadsCachedConfigOnInit() throws {
        let config = RemoteConfig(entries: [
            ConfigEntry(key: "init_flag", value: .string("from_cache"))
        ])
        try cache.save(config)

        let manager = makeManager()

        XCTAssertEqual(manager.config.stringValue(forKey: "init_flag"), "from_cache")
    }

    func testFetchErrorSetsLastError() async {
        let provider = MockConfigProvider(shouldFail: true, error: ConfigError.networkUnavailable)
        let manager = makeManager(provider: provider)

        do {
            try await manager.fetchConfig()
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertNotNil(manager.lastError)
            XCTAssertFalse(manager.isLoading)
        }
    }

    func testRefreshSwallowsErrors() async {
        let provider = MockConfigProvider(shouldFail: true)
        let manager = makeManager(provider: provider)

        await manager.refresh()

        XCTAssertNotNil(manager.lastError)
    }

    // MARK: - Combine Publisher

    func testConfigPublisherEmitsOnFetch() async throws {
        let entries = [ConfigEntry(key: "pub_flag", value: .double(3.14))]
        let provider = MockConfigProvider(entries: entries)
        let manager = makeManager(provider: provider)

        var received: [RemoteConfig] = []
        let cancellable = manager.configPublisher
            .dropFirst() // skip initial empty
            .sink { received.append($0) }

        try await manager.fetchConfig()

        // Let the subject propagate.
        _ = cancellable
        XCTAssertFalse(received.isEmpty)
        XCTAssertEqual(received.last?.doubleValue(forKey: "pub_flag"), 3.14)
    }

    func testTypedPublisher() async throws {
        let entries = [ConfigEntry(key: "count", value: .int(7))]
        let provider = MockConfigProvider(entries: entries)
        let manager = makeManager(provider: provider)

        var values: [Int] = []
        let cancellable = manager.publisher(for: "count", as: Int.self, default: 0)
            .sink { values.append($0) }

        try await manager.fetchConfig()

        _ = cancellable
        XCTAssertTrue(values.contains(7))
    }

    // MARK: - Experiments

    func testExperimentAssignment() async throws {
        let variant = Experiment.Variant(
            name: "treatment",
            weight: 1.0,
            flagOverrides: ["button_color": .string("green")]
        )
        assigner.assignedVariant = variant

        let experiment = Experiment(
            key: "color_exp",
            salt: "salt",
            variants: [variant]
        )

        let manager = makeManager(experiments: [experiment])

        XCTAssertEqual(manager.experimentAssignments["color_exp"]?.name, "treatment")
        XCTAssertEqual(manager.config.stringValue(forKey: "button_color"), "green")
    }

    func testGetVariantLogsExposure() async throws {
        let variant = Experiment.Variant(name: "control", weight: 1.0)
        assigner.assignedVariant = variant

        let experiment = Experiment(key: "test_exp", variants: [variant])
        let manager = makeManager(experiments: [experiment])

        let result = await manager.getVariant(forExperiment: "test_exp")

        XCTAssertEqual(result?.name, "control")
        let events = await logger.loggedEvents
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events.first?.experimentKey, "test_exp")
        XCTAssertEqual(events.first?.variantName, "control")
    }

    func testGetVariantReturnsNilForUnknownExperiment() async {
        let manager = makeManager()
        let result = await manager.getVariant(forExperiment: "nonexistent")
        XCTAssertNil(result)
    }

    // MARK: - Polling

    func testStartAndStopPolling() {
        let manager = makeManager()
        manager.startPolling(interval: 60)
        // Just verify it doesn't crash and can be stopped.
        manager.stopPolling()
    }
}
