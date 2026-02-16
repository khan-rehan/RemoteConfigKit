import SwiftUI

/// An environment key that provides access to the ``RemoteConfigManager``.
private struct RemoteConfigManagerKey: EnvironmentKey {
    static let defaultValue: RemoteConfigManager? = nil
}

extension EnvironmentValues {
    public var remoteConfigManager: RemoteConfigManager? {
        get { self[RemoteConfigManagerKey.self] }
        set { self[RemoteConfigManagerKey.self] = newValue }
    }
}
