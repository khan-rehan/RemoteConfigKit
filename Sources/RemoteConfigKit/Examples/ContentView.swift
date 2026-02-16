import SwiftUI

/// A demo view showcasing RemoteConfigKit functionality with tabs for flags and experiments.
public struct ExampleContentView: View {
    @StateObject private var manager: RemoteConfigManager

    public init(manager: RemoteConfigManager) {
        _manager = StateObject(wrappedValue: manager)
    }

    public var body: some View {
        TabView {
            NavigationStack {
                FeatureFlagDemoView()
                    .navigationTitle("Feature Flags")
            }
            .tabItem {
                Label("Flags", systemImage: "flag")
            }

            NavigationStack {
                ExperimentDemoView()
                    .navigationTitle("Experiments")
            }
            .tabItem {
                Label("Experiments", systemImage: "flask")
            }

            NavigationStack {
                RemoteConfigDebugView()
            }
            .tabItem {
                Label("Debug", systemImage: "ladybug")
            }
        }
        .remoteConfig(manager)
        .task {
            await manager.refresh()
        }
    }
}
