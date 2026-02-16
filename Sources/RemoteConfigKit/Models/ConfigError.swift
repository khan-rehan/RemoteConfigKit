import Foundation

/// Errors that can occur during remote config operations.
public enum ConfigError: Error, Sendable, Equatable {
    case networkUnavailable
    case invalidResponse(statusCode: Int)
    case decodingFailed(String)
    case unknown(String)
}

extension ConfigError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .networkUnavailable:
            return "Network is unavailable."
        case .invalidResponse(let statusCode):
            return "Invalid response with status code \(statusCode)."
        case .decodingFailed(let detail):
            return "Failed to decode response: \(detail)"
        case .unknown(let detail):
            return "An unknown error occurred: \(detail)"
        }
    }
}
