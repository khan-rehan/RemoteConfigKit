import SwiftUI
import RemoteConfigKit

// MARK: - Mutable Provider (so we can change flags from the UI)

final class InteractiveConfigProvider: ConfigProviding, @unchecked Sendable {
    private let lock = NSLock()
    private var _entries: [ConfigEntry]

    var entries: [ConfigEntry] {
        get { lock.lock(); defer { lock.unlock() }; return _entries }
        set { lock.lock(); defer { lock.unlock() }; _entries = newValue }
    }

    init(entries: [ConfigEntry]) { _entries = entries }

    func fetchConfig() async throws -> RemoteConfig {
        RemoteConfig(entries: entries)
    }
}

// MARK: - App

@main
struct RemoteConfigKitDemoApp: App {
    @StateObject private var manager: RemoteConfigManager
    private let provider: InteractiveConfigProvider

    init() {
        let provider = InteractiveConfigProvider(entries: [
            ConfigEntry(key: "show_premium_banner", value: .bool(true)),
            ConfigEntry(key: "welcome_message", value: .string("Welcome to our app!")),
            ConfigEntry(key: "max_upload_mb", value: .int(25)),
            ConfigEntry(key: "animation_speed", value: .double(1.0)),
        ])
        self.provider = provider

        let experiments = [
            Experiment(
                key: "buy_button_color",
                salt: "v1",
                variants: [
                    Experiment.Variant(name: "blue", weight: 50, flagOverrides: ["button_color": .string("blue")]),
                    Experiment.Variant(name: "green", weight: 50, flagOverrides: ["button_color": .string("green")]),
                ]
            )
        ]

        _manager = StateObject(wrappedValue: RemoteConfigManager(
            provider: provider,
            experiments: experiments,
            userId: "user-42"
        ))
    }

    var body: some Scene {
        WindowGroup {
            DemoTabView(provider: provider)
                .remoteConfig(manager)
                .task { await manager.refresh() }
        }
    }
}

// MARK: - Tab View

struct DemoTabView: View {
    let provider: InteractiveConfigProvider

    var body: some View {
        TabView {
            NavigationStack { LiveFlagsView(provider: provider) }
                .tabItem { Label("Flags", systemImage: "flag.fill") }

            NavigationStack { ExperimentLabView() }
                .tabItem { Label("A/B Lab", systemImage: "flask.fill") }
        }
    }
}

// MARK: - Tab 1: Live Feature Flags

struct LiveFlagsView: View {
    let provider: InteractiveConfigProvider
    @EnvironmentObject private var manager: RemoteConfigManager

    // Local editing state
    @State private var showBanner = true
    @State private var welcomeText = "Welcome to our app!"
    @State private var uploadLimit: Double = 25
    @State private var animSpeed: Double = 1.0

    // Animation
    @State private var rotation: Double = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {

                // ── LIVE PREVIEW SECTION ──
                Text("LIVE PREVIEW")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // 1) Premium banner — appears/disappears based on flag
                if manager.config.boolValue(forKey: "show_premium_banner") {
                    HStack {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.yellow)
                        Text("Premium Feature Unlocked!")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                    .padding()
                    .background(.blue.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                // 2) Welcome message — changes text
                Text(manager.config.stringValue(forKey: "welcome_message", default: "Hello"))
                    .font(.title2.bold())
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))

                // 3) Upload limit gauge
                let limit = manager.config.intValue(forKey: "max_upload_mb", default: 10)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Upload Limit")
                        .font(.subheadline.bold())
                    ProgressView(value: Double(limit), total: 100)
                        .tint(limit > 50 ? .green : .orange)
                    Text("\(limit) MB / 100 MB")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                // 4) Spinning shape — speed controlled by flag
                let speed = manager.config.doubleValue(forKey: "animation_speed", default: 1.0)
                VStack(spacing: 8) {
                    Text("Animation Speed: \(String(format: "%.1fx", speed))")
                        .font(.subheadline.bold())
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.purple.gradient)
                        .frame(width: 60, height: 60)
                        .rotationEffect(.degrees(rotation))
                }
                .padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                .onAppear { startSpinning(speed: speed) }
                .onChange(of: speed) { startSpinning(speed: $0) }

                Divider().padding(.vertical, 8)

                // ── CONTROLS SECTION ──
                Text("CHANGE FLAGS")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Toggle banner
                Toggle("Show Premium Banner", isOn: $showBanner)

                // Edit welcome message
                VStack(alignment: .leading) {
                    Text("Welcome Message")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Message", text: $welcomeText)
                        .textFieldStyle(.roundedBorder)
                }

                // Upload limit slider
                VStack(alignment: .leading) {
                    Text("Max Upload: \(Int(uploadLimit)) MB")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Slider(value: $uploadLimit, in: 5...100, step: 5)
                }

                // Animation speed slider
                VStack(alignment: .leading) {
                    Text("Animation Speed: \(String(format: "%.1f", animSpeed))x")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Slider(value: $animSpeed, in: 0.0...3.0, step: 0.5)
                }

                // APPLY BUTTON
                Button {
                    applyChanges()
                } label: {
                    Text("Push Config Update")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.blue, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)
                }
                .padding(.top, 8)
            }
            .padding()
            .animation(.easeInOut(duration: 0.4), value: manager.config.boolValue(forKey: "show_premium_banner"))
        }
        .navigationTitle("Feature Flags")
    }

    private func applyChanges() {
        provider.entries = [
            ConfigEntry(key: "show_premium_banner", value: .bool(showBanner)),
            ConfigEntry(key: "welcome_message", value: .string(welcomeText)),
            ConfigEntry(key: "max_upload_mb", value: .int(Int(uploadLimit))),
            ConfigEntry(key: "animation_speed", value: .double(animSpeed)),
        ]
        Task { await manager.refresh() }
    }

    private func startSpinning(speed: Double) {
        let duration = speed > 0 ? 2.0 / speed : 0
        if speed > 0 {
            withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) {
                rotation = 360
            }
        } else {
            withAnimation(.default) { rotation = 0 }
        }
    }
}

// MARK: - Tab 2: A/B Experiment Lab

struct ExperimentLabView: View {
    private let assigner = DeterministicExperimentAssigner()
    private let experiment = Experiment(
        key: "buy_button_color",
        salt: "v1",
        variants: [
            Experiment.Variant(name: "blue", weight: 50),
            Experiment.Variant(name: "green", weight: 50),
        ]
    )

    @State private var userId = "user-42"
    @State private var assignedVariant = ""
    @State private var blueCount = 0
    @State private var greenCount = 0
    @State private var totalSimulated = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // ── Current User ──
                Text("YOUR VARIANT")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 8) {
                    Text("User ID")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Enter user ID", text: $userId)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { evaluate() }
                        .onChange(of: userId) { _ in evaluate() }
                }

                // The actual button — its color changes based on experiment
                let color: Color = assignedVariant == "green" ? .green : .blue
                VStack(spacing: 8) {
                    Text("This user sees:")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Button {} label: {
                        Text("Buy Now — $9.99")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(color, in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(.white)
                    }

                    Text("Variant: \(assignedVariant)")
                        .font(.caption.monospaced())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(.secondary.opacity(0.15), in: Capsule())
                }

                // Quick user ID presets
                VStack(alignment: .leading, spacing: 8) {
                    Text("Try different users:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(["alice", "bob", "charlie", "diana", "eve", "frank", "grace", "henry"], id: \.self) { name in
                                Button(name) { userId = name }
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(userId == name ? Color.blue : Color.secondary.opacity(0.15), in: Capsule())
                                    .foregroundStyle(userId == name ? .white : .primary)
                            }
                        }
                    }
                }

                Divider().padding(.vertical, 4)

                // ── Distribution Simulation ──
                Text("DISTRIBUTION TEST")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text("Simulate 1000 random users to see the 50/50 split:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    simulateDistribution()
                } label: {
                    Text("Run Simulation")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.orange, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)
                }

                if totalSimulated > 0 {
                    VStack(spacing: 12) {
                        distributionBar(label: "Blue", count: blueCount, total: totalSimulated, color: .blue)
                        distributionBar(label: "Green", count: greenCount, total: totalSimulated, color: .green)
                    }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
        }
        .navigationTitle("A/B Experiment Lab")
        .onAppear { evaluate() }
    }

    private func evaluate() {
        let variant = assigner.assignVariant(userId: userId, experiment: experiment)
        assignedVariant = variant.name
    }

    private func simulateDistribution() {
        var blue = 0, green = 0
        for i in 0..<1000 {
            let v = assigner.assignVariant(userId: "sim-user-\(i)", experiment: experiment)
            if v.name == "blue" { blue += 1 } else { green += 1 }
        }
        withAnimation {
            blueCount = blue
            greenCount = green
            totalSimulated = 1000
        }
    }

    @ViewBuilder
    private func distributionBar(label: String, count: Int, total: Int, color: Color) -> some View {
        let pct = Double(count) / Double(total) * 100
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.subheadline.bold())
                Spacer()
                Text("\(count) users (\(String(format: "%.1f", pct))%)")
                    .font(.caption.monospaced())
            }
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 6)
                    .fill(color.gradient)
                    .frame(width: geo.size.width * CGFloat(pct / 100))
            }
            .frame(height: 24)
            .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 6))
        }
    }
}
