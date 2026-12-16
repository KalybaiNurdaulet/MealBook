import Foundation
import SwiftData

/// Persisted per-recipe user data: favorite flag, cooked mark, rating and note.
///
/// A class because SwiftData models must be reference types (each row has an identity).
/// A small snapshot of the meal (name, area, category, image) is stored so Profile
/// lists can be shown without a network request.
@Model
final class RecipeUserData {
    @Attribute(.unique) var recipeID: String
    var recipeName: String
    var area: String
    var category: String
    var thumbnailURLString: String?
    var isFavorite: Bool
    var isCooked: Bool
    var rating: Int?
    var note: String
    var updatedAt: Date

    init(summary: MealSummary) {
        recipeID = summary.id
        recipeName = summary.name
        area = summary.area ?? ""
        category = summary.category ?? ""
        thumbnailURLString = summary.thumbnailURL?.absoluteString
        isFavorite = false
        isCooked = false
        rating = nil
        note = ""
        updatedAt = .now
    }

    var review: Review {
        Review(rating: rating, isCooked: isCooked, note: note)
    }

    var summary: MealSummary {
        MealSummary(
            id: recipeID,
            name: recipeName,
            area: area,
            category: category,
            thumbnailURL: thumbnailURLString.flatMap(URL.init(string:))
        )
    }

    /// Refreshes the snapshot when newer data about the meal is available.
    func updateSnapshot(from summary: MealSummary) {
        recipeName = summary.name
        if let area = summary.area, !area.isEmpty { self.area = area }
        if let category = summary.category, !category.isEmpty { self.category = category }
        if let url = summary.thumbnailURL { thumbnailURLString = url.absoluteString }
    }
}
