import Foundation

/// A mock config provider for testing and SwiftUI previews.
/// Returns hardcoded entries with configurable delay and failure injection.
public final class MockConfigProvider: ConfigProviding, @unchecked Sendable {
    private let entries: [ConfigEntry]
    private let delay: Duration
    private let shouldFail: Bool
    private let error: Error

    public init(
        entries: [ConfigEntry] = MockConfigProvider.defaultEntries,
        delay: Duration = .zero,
        shouldFail: Bool = false,
        error: Error = ConfigError.networkUnavailable
    ) {
        self.entries = entries
        self.delay = delay
        self.shouldFail = shouldFail
        self.error = error
    }

    public func fetchConfig() async throws -> RemoteConfig {
        if delay != .zero {
            try await Task.sleep(for: delay)
        }
        if shouldFail {
            throw error
        }
        return RemoteConfig(entries: entries)
    }

    public static let defaultEntries: [ConfigEntry] = [
        ConfigEntry(key: "new_onboarding", value: .bool(true)),
        ConfigEntry(key: "max_upload_size_mb", value: .int(50)),
        ConfigEntry(key: "welcome_message", value: .string("Hello!")),
        ConfigEntry(key: "animation_speed", value: .double(1.5)),
        ConfigEntry(
            key: "checkout_button_color",
            value: .string("blue"),
            metadata: ConfigEntry.Metadata(experimentKey: "checkout_exp", variant: "control")
        )
    ]
}
