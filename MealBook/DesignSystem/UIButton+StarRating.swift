import UIKit

/// A row of five star buttons tagged 1...5 in Storyboard.
/// Shared by the rating sheet and the last step of cooking mode.
extension Array where Element == UIButton {
    /// Outlet collections have no guaranteed order, so stars are sorted by tag.
    var sortedByTag: [UIButton] {
        sorted { $0.tag < $1.tag }
    }

    func configureAsStarRating(identifierPrefix: String) {
        for button in sortedByTag {
            button.accessibilityIdentifier = "\(identifierPrefix).\(button.tag)"
            button.accessibilityLabel = String(localized: "\(button.tag) of \(Review.maxRating) stars")
        }
    }

    /// Filled vs outlined star shapes show the rating, not color alone.
    func renderStarRating(_ rating: Int) {
        for button in sortedByTag {
            let isFilled = button.tag <= rating
            button.setImage(UIImage(systemName: isFilled ? "star.fill" : "star"), for: .normal)
            button.accessibilityTraits = button.tag == rating ? [.button, .selected] : .button
        }
    }
}
