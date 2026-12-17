import Foundation

/// Title and availability of the "Add missing to shopping list" button.
struct CartButtonState: Equatable {
    let title: String
    let isEnabled: Bool

    /// - Parameters:
    ///   - missing: ingredients not crossed out on the checklist.
    ///   - inCart: of those, how many are already on the shopping list.
    init(missing: Int, inCart: Int) {
        if missing == 0 {
            title = String(localized: "You have everything")
            isEnabled = false
        } else if inCart >= missing {
            title = String(localized: "\(inCart) items on your shopping list")
            isEnabled = false
        } else {
            title = String(localized: "Add \(missing) missing to shopping list")
            isEnabled = true
        }
    }
}
