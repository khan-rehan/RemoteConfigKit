import Foundation

/// A development-only exposure logger that prints events to the console.
public struct ConsoleExposureLogger: ExposureLogging, Sendable {

    public init() {}

    public func logExposure(_ event: ExposureEvent) async {
        let formatter = ISO8601DateFormatter()
        let timestamp = formatter.string(from: event.timestamp)
        print("[ExposureLog] user=\(event.userId) experiment=\(event.experimentKey) variant=\(event.variantName) time=\(timestamp)")
    }
}
