import SwiftUI

/// A property wrapper that reads a typed feature flag value from the environment's ``RemoteConfigManager``.
///
/// Usage:
/// ```swift
/// @RemoteFlag("new_onboarding", default: false)
/// var showOnboarding: Bool
/// ```
@propertyWrapper
public struct RemoteFlag<Value>: DynamicProperty {
    @Environment(\.remoteConfigManager) private var manager

    private let key: String
    private let defaultValue: Value
    private let extractor: (FlagValue) -> Value?

    @MainActor public var wrappedValue: Value {
        guard let manager,
              let flagValue = manager.config.value(forKey: key),
              let extracted = extractor(flagValue) else {
            return defaultValue
        }
        return extracted
    }

    fileprivate init(key: String, default defaultValue: Value, extractor: @escaping (FlagValue) -> Value?) {
        self.key = key
        self.defaultValue = defaultValue
        self.extractor = extractor
    }
}

// MARK: - Constrained Initializers

extension RemoteFlag where Value == Bool {
    public init(_ key: String, default defaultValue: Bool) {
        self.init(key: key, default: defaultValue) { $0.boolValue }
    }
}

extension RemoteFlag where Value == String {
    public init(_ key: String, default defaultValue: String) {
        self.init(key: key, default: defaultValue) { $0.stringValue }
    }
}

extension RemoteFlag where Value == Int {
    public init(_ key: String, default defaultValue: Int) {
        self.init(key: key, default: defaultValue) { $0.intValue }
    }
}

extension RemoteFlag where Value == Double {
    public init(_ key: String, default defaultValue: Double) {
        self.init(key: key, default: defaultValue) { $0.doubleValue }
    }
}
