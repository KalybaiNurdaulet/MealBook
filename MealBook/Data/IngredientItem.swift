import Foundation
import SwiftData

/// One ingredient of one meal, as tracked by the user.
///
/// The same row backs both places where ingredients can be crossed out:
/// the checklist on the meal screen ("I have it") and the shopping list ("bought").
/// A class because SwiftData models must be reference types.
@Model
final class IngredientItem {
    var recipeID: String
    var recipeName: String
    var name: String
    var measure: String
    /// Crossed out: the user already has it or has bought it.
    var isChecked: Bool
    /// Shown on the shopping list.
    var isInCart: Bool
    var createdAt: Date

    init(ingredient: Ingredient, recipe: MealSummary) {
        recipeID = recipe.id
        recipeName = recipe.name
        name = ingredient.name
        measure = ingredient.measure
        isChecked = false
        isInCart = false
        createdAt = .now
    }
}
