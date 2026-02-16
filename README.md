# RemoteConfigKit

A Swift SDK for **feature flags** and **A/B experiments** — change your app's behavior instantly without an App Store update.

<p align="center">
  <img src="Assets/flags_tab.png" width="280" alt="Feature Flags Tab" />
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="Assets/ab_lab_tab.png" width="280" alt="A/B Experiment Lab Tab" />
</p>

---

## What Does This Do?

### Feature Flags

Turn features ON or OFF remotely. No app update needed.

```swift
@RemoteFlag("show_premium_banner", default: false)
var showBanner: Bool

var body: some View {
    if showBanner {
        PremiumBannerView()  // Only shows when the flag is ON
    }
}
```

You control the flag from your server. The app picks up the change. The UI updates.

### A/B Experiments

Show different versions of a feature to different users, then measure which one performs better.

```
Experiment: "buy_button_color"
├── 50% of users see → Blue button
└── 50% of users see → Green button
```

Each user always sees the same version (deterministic hashing), so results are reliable.

---

## Installation

Add RemoteConfigKit as a Swift Package dependency:

```swift
// Package.swift
dependencies: [
    .package(path: "../RemoteConfigKit")  // local
    // or from a git URL:
    // .package(url: "https://github.com/yourname/RemoteConfigKit.git", from: "1.0.0")
]
```

**Requirements:** iOS 16+ / macOS 13+ | Swift 5.9+ | No external dependencies

---

## Quick Start

### 1. Create a manager

```swift
import RemoteConfigKit

let manager = RemoteConfigManager(
    provider: URLSessionConfigProvider(url: configURL),  // fetches from your API
    experiments: [
        Experiment(
            key: "buy_button_color",
            salt: "v1",
            variants: [
                .init(name: "blue", weight: 50, flagOverrides: ["button_color": .string("blue")]),
                .init(name: "green", weight: 50, flagOverrides: ["button_color": .string("green")]),
            ]
        )
    ],
    userId: currentUser.id
)
```

### 2. Inject into SwiftUI

```swift
@main
struct MyApp: App {
    @StateObject private var manager = RemoteConfigManager(/* ... */)

    var body: some Scene {
        WindowGroup {
            ContentView()
                .remoteConfig(manager)  // injects into environment
        }
    }
}
```

### 3. Read flags in any view

```swift
struct SettingsView: View {
    @RemoteFlag("max_upload_mb", default: 10)
    var maxUpload: Int

    @RemoteFlag("welcome_message", default: "Hello!")
    var welcomeMessage: String

    var body: some View {
        Text(welcomeMessage)
        Text("Upload limit: \(maxUpload) MB")
    }
}
```

### 4. Fetch and refresh

```swift
// Fetch once
try await manager.fetchConfig()

// Or start polling every 5 minutes
manager.startPolling(interval: 300)
```

---

## Architecture

```
┌─────────────────────────────────────────────────────┐
│                    SwiftUI Views                     │
│            @RemoteFlag  /  @EnvironmentObject        │
├─────────────────────────────────────────────────────┤
│               RemoteConfigManager                    │
│       @MainActor ObservableObject orchestrator       │
│    @Published config  |  CurrentValueSubject         │
├──────────┬──────────┬───────────┬───────────────────┤
│ Provider │  Cache   │ Assigner  │  Exposure Logger   │
│ (fetch)  │ (save)   │ (hash)    │  (track)           │
└──────────┴──────────┴───────────┴───────────────────┘
   Protocol   Protocol    Protocol      Protocol
```

Every dependency is a **protocol**. Swap in mocks for testing. Zero I/O in unit tests.

| Component | Protocol | Default Implementation |
|---|---|---|
| Config fetcher | `ConfigProviding` | `URLSessionConfigProvider` (REST API) |
| Local cache | `ConfigCaching` | `UserDefaultsConfigCache` |
| Experiment assignment | `ExperimentAssigning` | `DeterministicExperimentAssigner` (SHA256) |
| Exposure tracking | `ExposureLogging` | `ConsoleExposureLogger` |

---

## Flag Types

RemoteConfigKit supports four value types:

```swift
FlagValue.bool(true)           // feature toggles
FlagValue.string("Hello!")     // text, colors, URLs
FlagValue.int(50)              // limits, counts
FlagValue.double(1.5)          // rates, multipliers
```

Each is fully `Codable`, `Hashable`, and `Sendable`.

---

## A/B Experiments

### How Assignment Works

```
SHA256("user-42" + "buy_button_color" + "v1") → hash
hash normalized to [0.0, 1.0) → 0.73
cumulative weights: blue=[0, 0.5), green=[0.5, 1.0)
0.73 falls in green → user sees green button
```

- **Deterministic** — same user always gets the same variant
- **No server round-trip** — works offline
- **Change the salt** to re-randomize assignments

### Exposure Tracking

When you check which variant a user is in, an exposure event is logged:

```swift
if let variant = await manager.getVariant(forExperiment: "buy_button_color") {
    // Exposure event automatically sent to your logger
    showButton(color: variant.name)
}
```

---

## Combine Support

Every `ConfigProviding` conformer gets a Combine publisher for free:

```swift
// Built-in typed publisher
manager.publisher(for: "max_upload_mb", as: Int.self, default: 10)
    .sink { limit in print("New limit: \(limit)") }

// Full config stream
manager.configPublisher
    .sink { config in print("Config updated") }
```

---

## Testing

All dependencies are protocol-based, so testing is straightforward:

```swift
let provider = MockConfigProvider(entries: [
    ConfigEntry(key: "feature_x", value: .bool(true))
])

let manager = RemoteConfigManager(
    provider: provider,
    cache: mockCache,
    assigner: mockAssigner,
    exposureLogger: mockLogger
)

try await manager.fetchConfig()
XCTAssertEqual(manager.config.boolValue(forKey: "feature_x"), true)
```

### Run Tests

```bash
cd RemoteConfigKit
swift test
```

```
Test Suite 'All tests' passed.
  Executed 41 tests, with 0 failures in 0.067 seconds

  ConfigEntryTests              5 tests  ✓
  DeterministicAssignerTests    6 tests  ✓
  FlagValueTests                9 tests  ✓
  RemoteConfigManagerTests     11 tests  ✓
  URLSessionProviderTests       5 tests  ✓
  UserDefaultsCacheTests        5 tests  ✓
```

---

## Demo App

An interactive demo app is included in the `Demo/` folder. It runs on the iOS simulator and lets you see the SDK in action.

### Flags Tab

Change flag values with toggles and sliders, tap **"Push Config Update"**, and watch the UI respond instantly:

- Toggle a banner ON/OFF
- Edit the welcome message text
- Drag the upload limit slider — progress bar fills up
- Adjust animation speed — the spinning shape speeds up or stops

### A/B Lab Tab

- Tap different user names (alice, bob, charlie...) — the **"Buy Now"** button flips between blue and green depending on which variant that user is hashed into
- Tap **"Run Simulation"** — assigns 1000 fake users and shows animated bar charts proving the ~50/50 split

### Run the Demo

```bash
cd RemoteConfigKit/Demo
open RemoteConfigKitDemo.xcodeproj
# Select an iPhone simulator → Run (Cmd+R)
```

---

## Repo Structure

```
RemoteConfigKit/
├── Package.swift                          # SPM manifest (iOS 16+, macOS 13+)
├── README.md
├── Assets/                                # Screenshots
│
├── Sources/RemoteConfigKit/
│   ├── Models/                            # FlagValue, ConfigEntry, RemoteConfig,
│   │                                      #   Experiment, ExposureEvent, ConfigError
│   ├── Protocols/                         # ConfigProviding, ConfigCaching,
│   │                                      #   ExperimentAssigning, ExposureLogging
│   ├── Core/                              # RemoteConfigManager
│   ├── Providers/                         # URLSessionConfigProvider, MockConfigProvider
│   ├── Cache/                             # UserDefaultsConfigCache
│   ├── Experiments/                       # DeterministicExperimentAssigner,
│   │                                      #   ConsoleExposureLogger
│   ├── SwiftUI/                           # @RemoteFlag, EnvironmentKey,
│   │                                      #   view modifier, debug overlay
│   └── Examples/                          # Example views (reusable in your app)
│
├── Tests/RemoteConfigKitTests/
│   ├── Mocks/                             # MockConfigCache, MockExperimentAssigner,
│   │                                      #   MockExposureLogger
│   ├── Models/                            # FlagValueTests, ConfigEntryTests
│   ├── Core/                              # RemoteConfigManagerTests
│   ├── Cache/                             # UserDefaultsConfigCacheTests
│   ├── Experiments/                       # DeterministicExperimentAssignerTests
│   └── Providers/                         # URLSessionConfigProviderTests
│
└── Demo/                                  # Interactive demo app
    ├── RemoteConfigKitDemo.xcodeproj/
    └── RemoteConfigKitDemo/
        └── RemoteConfigKitDemoApp.swift   # Flags tab + A/B Lab tab
```

---

## Key Design Decisions

| Decision | Why |
|---|---|
| `@MainActor` on manager | `ObservableObject` + `@Published` must be on main thread. Compiler-enforced. |
| Protocol for every dependency | Each protocol is a test seam. Manager tests have zero I/O. |
| `CurrentValueSubject` + `@Published` | Subject for Combine operators. Published for SwiftUI view invalidation. |
| Deterministic hash assignment | No server needed. Works offline. Same user always sees same variant. |
| `Sendable` on all protocols | Swift concurrency safety at compile time. |
| Default Combine bridge in protocol extension | Conformers only implement `async/await`. Get Combine for free. |

---

## License

MIT
