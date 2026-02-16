import SwiftUI

/// Demonstrates `@RemoteFlag` property wrapper usage for reading feature flags.
public struct FeatureFlagDemoView: View {
    @RemoteFlag("new_onboarding", default: false)
    private var showNewOnboarding: Bool

    @RemoteFlag("welcome_message", default: "Welcome!")
    private var welcomeMessage: String

    @RemoteFlag("max_upload_size_mb", default: 10)
    private var maxUploadSize: Int

    @RemoteFlag("animation_speed", default: 1.0)
    private var animationSpeed: Double

    @EnvironmentObject private var manager: RemoteConfigManager

    public init() {}

    public var body: some View {
        List {
            Section("Flag Values") {
                LabeledContent("New Onboarding") {
                    Image(systemName: showNewOnboarding ? "checkmark.circle.fill" : "xmark.circle")
                        .foregroundStyle(showNewOnboarding ? .green : .red)
                }

                LabeledContent("Welcome Message") {
                    Text(welcomeMessage)
                        .foregroundStyle(.secondary)
                }

                LabeledContent("Max Upload (MB)") {
                    Text("\(maxUploadSize)")
                        .foregroundStyle(.secondary)
                }

                LabeledContent("Animation Speed") {
                    Text(String(format: "%.1fx", animationSpeed))
                        .foregroundStyle(.secondary)
                }
            }

            Section("Status") {
                if manager.isLoading {
                    HStack {
                        ProgressView()
                        Text("Loading...")
                    }
                }

                if let error = manager.lastError {
                    Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button("Refresh Config") {
                    Task {
                        await manager.refresh()
                    }
                }
            }
        }
    }
}
