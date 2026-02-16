import XCTest
@testable import RemoteConfigKit

final class ConfigEntryTests: XCTestCase {

    func testInitWithDefaults() {
        let entry = ConfigEntry(key: "flag", value: .bool(true))
        XCTAssertEqual(entry.key, "flag")
        XCTAssertEqual(entry.value, .bool(true))
        XCTAssertNil(entry.metadata.experimentKey)
        XCTAssertNil(entry.metadata.variant)
    }

    func testInitWithMetadata() {
        let entry = ConfigEntry(
            key: "color",
            value: .string("red"),
            metadata: ConfigEntry.Metadata(experimentKey: "exp_1", variant: "treatment")
        )
        XCTAssertEqual(entry.metadata.experimentKey, "exp_1")
        XCTAssertEqual(entry.metadata.variant, "treatment")
    }

    func testCodableRoundTrip() throws {
        let entry = ConfigEntry(
            key: "max_items",
            value: .int(10),
            metadata: ConfigEntry.Metadata(experimentKey: "exp_2", variant: "control")
        )
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let data = try encoder.encode(entry)
        let decoded = try decoder.decode(ConfigEntry.self, from: data)

        XCTAssertEqual(decoded.key, entry.key)
        XCTAssertEqual(decoded.value, entry.value)
        XCTAssertEqual(decoded.metadata, entry.metadata)
    }

    func testRemoteConfigTypedAccessors() {
        let config = RemoteConfig(entries: [
            ConfigEntry(key: "enabled", value: .bool(true)),
            ConfigEntry(key: "name", value: .string("test")),
            ConfigEntry(key: "count", value: .int(5)),
            ConfigEntry(key: "ratio", value: .double(0.75)),
        ])

        XCTAssertEqual(config.boolValue(forKey: "enabled"), true)
        XCTAssertEqual(config.stringValue(forKey: "name"), "test")
        XCTAssertEqual(config.intValue(forKey: "count"), 5)
        XCTAssertEqual(config.doubleValue(forKey: "ratio"), 0.75)

        // Defaults when key is missing.
        XCTAssertEqual(config.boolValue(forKey: "missing", default: false), false)
        XCTAssertEqual(config.stringValue(forKey: "missing", default: "n/a"), "n/a")
        XCTAssertEqual(config.intValue(forKey: "missing", default: -1), -1)
        XCTAssertEqual(config.doubleValue(forKey: "missing", default: 0.0), 0.0)
    }

    func testRemoteConfigMerging() {
        let base = RemoteConfig(entries: [
            ConfigEntry(key: "a", value: .bool(true)),
            ConfigEntry(key: "b", value: .int(1)),
        ])
        let overlay = RemoteConfig(entries: [
            ConfigEntry(key: "b", value: .int(2)),
            ConfigEntry(key: "c", value: .string("new")),
        ])

        let merged = base.merging(with: overlay)

        XCTAssertEqual(merged.boolValue(forKey: "a"), true)
        XCTAssertEqual(merged.intValue(forKey: "b"), 2)
        XCTAssertEqual(merged.stringValue(forKey: "c"), "new")
    }
}
