import Foundation

/// The user's personal feedback on a recipe.
struct Review: Equatable {
    static let maxRating = 5

    /// 1...5, or `nil` when the user has not rated the recipe.
    var rating: Int?
    var isCooked: Bool
    var note: String

    static let empty = Review(rating: nil, isCooked: false, note: "")

    init(rating: Int?, isCooked: Bool, note: String) {
        self.rating = Review.normalizedRating(rating)
        self.isCooked = isCooked
        self.note = note
    }

    /// Clamps the rating to 1...5; zero or negative values mean "not rated".
    static func normalizedRating(_ value: Int?) -> Int? {
        guard let value, value > 0 else { return nil }
        return min(value, maxRating)
    }

    /// Result of tapping Done in cooking mode: the dish becomes cooked, a new rating
    /// replaces the old one (no rating keeps the old one), and the note is kept.
    func finishedCooking(rating newRating: Int?) -> Review {
        Review(rating: Review.normalizedRating(newRating) ?? rating, isCooked: true, note: note)
    }

    /// "★★★★☆" for a rating of 4.
    static func starsText(for rating: Int) -> String {
        let filled = min(max(rating, 0), maxRating)
        return String(repeating: "★", count: filled) + String(repeating: "☆", count: maxRating - filled)
    }

    /// VoiceOver text for a rating, so the stars are not conveyed by symbols alone.
    static func accessibilityText(for rating: Int) -> String {
        String(localized: "Rated \(rating) of \(maxRating) stars")
    }
}
