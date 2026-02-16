import Foundation

/// Logs experiment exposure events for analytics.
public protocol ExposureLogging: Sendable {
    /// Logs that a user was exposed to a specific experiment variant.
    func logExposure(_ event: ExposureEvent) async
}
