import Foundation

// MARK: - Category

/// Categories offered by the segmented control on the Recipes screen.
enum MealCategory: String, CaseIterable, Codable {
    case chicken = "Chicken"
    case beef = "Beef"
    case seafood = "Seafood"
    case dessert = "Dessert"

    var title: String {
        switch self {
        case .chicken: String(localized: "Chicken")
        case .beef: String(localized: "Beef")
        case .seafood: String(localized: "Seafood")
        case .dessert: String(localized: "Dessert")
        }
    }
}

// MARK: - Summary

/// Short description of a meal, enough for a list row and for opening the detail screen.
struct MealSummary: Hashable {
    let id: String
    let name: String
    let area: String?
    let category: String?
    let thumbnailURL: URL?

    /// "Japanese · Chicken". Empty parts are skipped.
    var metaText: String {
        [area, category]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }
}

// MARK: - Meal

/// Full meal loaded from the detail endpoint.
struct Meal {
    let id: String
    let name: String
    let category: String
    let area: String
    let instructions: String
    let thumbnailURL: URL?
    let ingredients: [Ingredient]
    let steps: [CookingStep]

    var summary: MealSummary {
        MealSummary(id: id, name: name, area: area, category: category, thumbnailURL: thumbnailURL)
    }
}

struct Ingredient: Equatable {
    let name: String
    let measure: String
}

/// One instruction in cooking mode. There is intentionally no duration field:
/// if a step has a time, it is part of `text` (e.g. "bake for 25 minutes").
struct CookingStep: Equatable {
    /// 1-based position within the recipe.
    let number: Int
    let text: String
}
