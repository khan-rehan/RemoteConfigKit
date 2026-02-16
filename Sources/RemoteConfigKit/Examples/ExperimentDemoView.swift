import SwiftUI

/// Demonstrates experiment variant assignment and exposure tracking.
public struct ExperimentDemoView: View {
    @EnvironmentObject private var manager: RemoteConfigManager
    @State private var exposedVariant: String?

    public init() {}

    public var body: some View {
        List {
            Section("Active Experiments") {
                if manager.experimentAssignments.isEmpty {
                    Text("No experiments configured.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(
                        Array(manager.experimentAssignments.keys.sorted()),
                        id: \.self
                    ) { experimentKey in
                        if let variant = manager.experimentAssignments[experimentKey] {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(experimentKey)
                                    .font(.headline)
                                HStack {
                                    Text("Variant:")
                                        .foregroundStyle(.secondary)
                                    Text(variant.name)
                                        .fontWeight(.medium)
                                }
                                .font(.subheadline)

                                if !variant.flagOverrides.isEmpty {
                                    Text("Overrides: \(variant.flagOverrides.keys.joined(separator: ", "))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }

            Section("Exposure Tracking") {
                if let exposedVariant {
                    Label("Exposure logged: \(exposedVariant)", systemImage: "checkmark.circle")
                        .foregroundStyle(.green)
                }

                ForEach(
                    Array(manager.experimentAssignments.keys.sorted()),
                    id: \.self
                ) { experimentKey in
                    Button("Log Exposure: \(experimentKey)") {
                        Task {
                            if let variant = await manager.getVariant(forExperiment: experimentKey) {
                                exposedVariant = "\(experimentKey) → \(variant.name)"
                            }
                        }
                    }
                }

                if manager.experimentAssignments.isEmpty {
                    Text("Configure experiments to test exposure logging.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
