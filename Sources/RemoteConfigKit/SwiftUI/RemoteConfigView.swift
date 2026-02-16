import SwiftUI

// MARK: - View Modifier

/// A view modifier that injects a ``RemoteConfigManager`` into the SwiftUI environment.
struct RemoteConfigModifier: ViewModifier {
    let manager: RemoteConfigManager

    func body(content: Content) -> some View {
        content
            .environment(\.remoteConfigManager, manager)
            .environmentObject(manager)
    }
}

extension View {
    /// Injects the given ``RemoteConfigManager`` into the environment for this view hierarchy.
    public func remoteConfig(_ manager: RemoteConfigManager) -> some View {
        modifier(RemoteConfigModifier(manager: manager))
    }
}

// MARK: - Debug Overlay

/// A debug overlay that displays the current config entries and experiment assignments.
public struct RemoteConfigDebugView: View {
    @EnvironmentObject private var manager: RemoteConfigManager

    public init() {}

    public var body: some View {
        List {
            Section("Feature Flags") {
                ForEach(manager.config.allEntries, id: \.key) { entry in
                    HStack {
                        Text(entry.key)
                            .font(.caption.monospaced())
                        Spacer()
                        Text(flagDescription(entry.value))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("Experiments") {
                if manager.experimentAssignments.isEmpty {
                    Text("No experiments active")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(manager.experimentAssignments.keys.sorted()), id: \.self) { key in
                        if let variant = manager.experimentAssignments[key] {
                            HStack {
                                Text(key)
                                    .font(.caption.monospaced())
                                Spacer()
                                Text(variant.name)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            if let error = manager.lastError {
                Section("Last Error") {
                    Text(error.localizedDescription)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Remote Config Debug")
    }

    private func flagDescription(_ value: FlagValue) -> String {
        switch value {
        case .bool(let v): return "\(v)"
        case .string(let v): return "\"\(v)\""
        case .int(let v): return "\(v)"
        case .double(let v): return "\(v)"
        }
    }
}
