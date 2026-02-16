import XCTest
@testable import RemoteConfigKit

final class UserDefaultsConfigCacheTests: XCTestCase {

    private var defaults: UserDefaults!
    private var cache: UserDefaultsConfigCache!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "com.remoteconfigkit.tests.\(UUID().uuidString)")!
        cache = UserDefaultsConfigCache(defaults: defaults, namespace: "test")
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: defaults.description)
        super.tearDown()
    }

    func testSaveAndLoad() throws {
        let config = RemoteConfig(entries: [
            ConfigEntry(key: "flag_a", value: .bool(true)),
            ConfigEntry(key: "flag_b", value: .int(42)),
        ])

        try cache.save(config)
        let loaded = try cache.load()

        XCTAssertNotNil(loaded)
        XCTAssertEqual(loaded?.boolValue(forKey: "flag_a"), true)
        XCTAssertEqual(loaded?.intValue(forKey: "flag_b"), 42)
    }

    func testLoadReturnsNilWhenEmpty() throws {
        let loaded = try cache.load()
        XCTAssertNil(loaded)
    }

    func testClear() throws {
        let config = RemoteConfig(entries: [
            ConfigEntry(key: "x", value: .string("y"))
        ])

        try cache.save(config)
        try cache.clear()

        let loaded = try cache.load()
        XCTAssertNil(loaded)
        XCTAssertNil(cache.lastCachedDate)
    }

    func testLastCachedDate() throws {
        XCTAssertNil(cache.lastCachedDate)

        let config = RemoteConfig(entries: [])
        try cache.save(config)

        XCTAssertNotNil(cache.lastCachedDate)
    }

    func testOverwriteExistingCache() throws {
        let config1 = RemoteConfig(entries: [
            ConfigEntry(key: "v", value: .int(1))
        ])
        let config2 = RemoteConfig(entries: [
            ConfigEntry(key: "v", value: .int(2))
        ])

        try cache.save(config1)
        try cache.save(config2)

        let loaded = try cache.load()
        XCTAssertEqual(loaded?.intValue(forKey: "v"), 2)
    }
}
