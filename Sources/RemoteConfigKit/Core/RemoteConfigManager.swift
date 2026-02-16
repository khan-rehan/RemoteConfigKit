import Combine
import Foundation

/// The central orchestrator for remote configuration, feature flags, and A/B experiments.
///
/// `RemoteConfigManager` is an `ObservableObject` restricted to `@MainActor` so that
/// its `@Published` properties can safely drive SwiftUI views.
@MainActor
public final class RemoteConfigManager: ObservableObject {

    // MARK: - Published State

    @Published public private(set) var config: RemoteConfig
    @Published public private(set) var isLoading = false
    @Published public private(set) var lastError: Error?
    @Published public private(set) var experimentAssignments: [String: Experiment.Variant] = [:]

    // MARK: - Combine Publisher API

    /// A subject that emits the latest config snapshot.
    public let configSubject: CurrentValueSubject<RemoteConfig, Never>

    /// A publisher that emits the latest config.
    public var configPublisher: AnyPublisher<RemoteConfig, Never> {
        configSubject.eraseToAnyPublisher()
    }

    /// Returns a publisher that extracts a typed value for the given key.
    public func publisher<T>(
        for key: String,
        as type: T.Type,
        default defaultValue: T
    ) -> AnyPublisher<T, Never> where T: Equatable {
        configSubject
            .map { config -> T in
                guard let flagValue = config.value(forKey: key) else { return defaultValue }
                switch flagValue {
                case .bool(let v): return (v as? T) ?? defaultValue
                case .string(let v): return (v as? T) ?? defaultValue
                case .int(let v): return (v as? T) ?? defaultValue
                case .double(let v): return (v as? T) ?? defaultValue
                }
            }
            .removeDuplicates()
            .eraseToAnyPublisher()
    }

    // MARK: - Dependencies

    private let provider: any ConfigProviding
    private let cache: any ConfigCaching
    private let assigner: any ExperimentAssigning
    private let exposureLogger: any ExposureLogging
    private let experiments: [Experiment]
    private let userId: String

    // MARK: - Polling

    private var pollingCancellable: AnyCancellable?

    // MARK: - Init

    public init(
        provider: any ConfigProviding = MockConfigProvider(),
        cache: any ConfigCaching = UserDefaultsConfigCache(),
        assigner: any ExperimentAssigning = DeterministicExperimentAssigner(),
        exposureLogger: any ExposureLogging = ConsoleExposureLogger(),
        experiments: [Experiment] = [],
        userId: String = UUID().uuidString
    ) {
        self.provider = provider
        self.cache = cache
        self.assigner = assigner
        self.exposureLogger = exposureLogger
        self.experiments = experiments
        self.userId = userId

        // Try to load cached config first.
        let initialConfig: RemoteConfig
        if let cached = try? cache.load() {
            initialConfig = cached
        } else {
            initialConfig = RemoteConfig()
        }

        self.config = initialConfig
        self.configSubject = CurrentValueSubject(initialConfig)

        // Evaluate experiments with whatever config we have.
        evaluateExperiments()
    }

    // MARK: - Fetch

    /// Fetches config from the provider, updates state, caches the result, and re-evaluates experiments.
    public func fetchConfig() async throws {
        isLoading = true
        lastError = nil

        do {
            let fetched = try await provider.fetchConfig()
            config = fetched
            configSubject.send(fetched)
            try? cache.save(fetched)
            evaluateExperiments()
            isLoading = false
        } catch {
            lastError = error
            isLoading = false
            throw error
        }
    }

    /// Convenience non-throwing refresh that swallows errors.
    public func refresh() async {
        try? await fetchConfig()
    }

    // MARK: - Polling

    /// Starts polling for config updates at the given interval.
    public func startPolling(interval: TimeInterval = 300) {
        stopPolling()
        pollingCancellable = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                Task { @MainActor in
                    await self.refresh()
                }
            }
    }

    /// Stops the polling timer.
    public func stopPolling() {
        pollingCancellable?.cancel()
        pollingCancellable = nil
    }

    // MARK: - Experiments

    /// Evaluates all experiments and applies flag overrides to the current config.
    private func evaluateExperiments() {
        var assignments: [String: Experiment.Variant] = [:]
        var overriddenConfig = config

        for experiment in experiments {
            let variant = assigner.assignVariant(userId: userId, experiment: experiment)
            assignments[experiment.key] = variant

            // Apply flag overrides from the assigned variant.
            if !variant.flagOverrides.isEmpty {
                let overrideEntries = variant.flagOverrides.map { key, value in
                    ConfigEntry(
                        key: key,
                        value: value,
                        metadata: ConfigEntry.Metadata(
                            experimentKey: experiment.key,
                            variant: variant.name
                        )
                    )
                }
                overriddenConfig = overriddenConfig.merging(with: RemoteConfig(entries: overrideEntries))
            }
        }

        experimentAssignments = assignments
        config = overriddenConfig
        configSubject.send(overriddenConfig)
    }

    /// Returns the assigned variant for an experiment and logs an exposure event.
    public func getVariant(forExperiment experimentKey: String) async -> Experiment.Variant? {
        guard let variant = experimentAssignments[experimentKey] else { return nil }

        let event = ExposureEvent(
            userId: userId,
            experimentKey: experimentKey,
            variantName: variant.name
        )
        await exposureLogger.logExposure(event)

        return variant
    }
}
