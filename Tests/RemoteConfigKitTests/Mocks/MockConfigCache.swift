import Foundation
@testable import RemoteConfigKit

final class MockConfigCache: ConfigCaching, @unchecked Sendable {
    private let lock = NSLock()
    private var storedConfig: RemoteConfig?
    private var storedDate: Date?

    var saveCallCount = 0
    var loadCallCount = 0
    var clearCallCount = 0
    var shouldThrowOnSave = false
    var shouldThrowOnLoad = false

    func save(_ config: RemoteConfig) throws {
        lock.lock()
        defer { lock.unlock() }
        saveCallCount += 1
        if shouldThrowOnSave {
            throw ConfigError.unknown("Mock save error")
        }
        storedConfig = config
        storedDate = Date()
    }

    func load() throws -> RemoteConfig? {
        lock.lock()
        defer { lock.unlock() }
        loadCallCount += 1
        if shouldThrowOnLoad {
            throw ConfigError.unknown("Mock load error")
        }
        return storedConfig
    }

    func clear() throws {
        lock.lock()
        defer { lock.unlock() }
        clearCallCount += 1
        storedConfig = nil
        storedDate = nil
    }

    var lastCachedDate: Date? {
        lock.lock()
        defer { lock.unlock() }
        return storedDate
    }
}
