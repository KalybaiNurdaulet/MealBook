import Foundation

/// Errors produced by the networking layer, mapped to user-facing messages.
enum APIError: Error, Equatable {
    case invalidURL
    case noConnection
    case badStatus(Int)
    case decoding
    case notFound

    var message: String {
        switch self {
        case .noConnection:
            String(localized: "Check your internet connection and try again.")
        case .notFound:
            String(localized: "This recipe is no longer available.")
        case .invalidURL, .badStatus, .decoding:
            String(localized: "Something went wrong on our side. Please try again.")
        }
    }
}
