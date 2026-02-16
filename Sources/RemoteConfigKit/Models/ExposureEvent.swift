import Foundation

/// An event recording that a user was exposed to a specific experiment variant.
public struct ExposureEvent: Codable, Hashable, Sendable {
    public let userId: String
    public let experimentKey: String
    public let variantName: String
    public let timestamp: Date

    public init(
        userId: String,
        experimentKey: String,
        variantName: String,
        timestamp: Date = Date()
    ) {
        self.userId = userId
        self.experimentKey = experimentKey
        self.variantName = variantName
        self.timestamp = timestamp
    }
}
