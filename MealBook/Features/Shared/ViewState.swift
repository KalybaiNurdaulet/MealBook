import Foundation

/// What a screen that loads remote data is currently showing.
enum ViewState<Value> {
    case loading
    case loaded(Value)
    case failed(message: String)

    /// Builds the failed state from any error thrown while loading.
    static func failure(_ error: Error) -> ViewState {
        .failed(message: (error as? APIError)?.message ?? APIError.noConnection.message)
    }
}
