import Foundation

/// A meal suggested to the user, with the reason shown under its name.
struct Recommendation: Equatable {
    enum Reason: Equatable {
        case likedCuisine(String)
        case sameCuisine(String)
        case favoriteCategory(String)
        case similar

        var text: String {
            switch self {
            case .likedCuisine(let area): String(localized: "You like \(area) food")
            case .sameCuisine(let area): String(localized: "Also \(area)")
            case .favoriteCategory(let category): String(localized: "Your favorite: \(category)")
            case .similar: String(localized: "Similar dish")
            }
        }
    }

    let meal: MealSummary
    let reason: Reason
}

/// What the engine knows about the user's taste.
struct TasteProfile: Equatable {
    /// Cuisines of meals the user favorited or rated 4–5 stars.
    var likedAreas: Set<String> = []
    /// Meals the user already cooked; they are not recommended again.
    var cookedIDs: Set<String> = []
    var favoriteCategory: MealCategory?

    init(likedAreas: Set<String> = [], cookedIDs: Set<String> = [], favoriteCategory: MealCategory? = nil) {
        self.likedAreas = likedAreas
        self.cookedIDs = cookedIDs
        self.favoriteCategory = favoriteCategory
    }

    init(entries: [RecipeUserData], favoriteCategory: MealCategory?) {
        let liked = entries.filter { $0.isFavorite || ($0.rating ?? 0) >= 4 }
        likedAreas = Set(liked.map(\.area).filter { !$0.isEmpty })
        cookedIDs = Set(entries.filter(\.isCooked).map(\.recipeID))
        self.favoriteCategory = favoriteCategory
    }
}

/// Ranks candidate meals for the "You may also like" list.
///
/// Scoring: +3 for a cuisine the user liked, +2 for the same cuisine as the open meal,
/// +1 for the favorite category from the profile. The open meal, duplicates and
/// already cooked meals are skipped. Ties keep the API order.
enum RecommendationEngine {
    static func recommend(
        from candidates: [MealSummary],
        for current: MealSummary,
        taste: TasteProfile,
        limit: Int = 10
    ) -> [Recommendation] {
        var seen: Set<String> = [current.id]
        var scored: [(recommendation: Recommendation, score: Int, order: Int)] = []

        for (order, meal) in candidates.enumerated() {
            guard !seen.contains(meal.id), !taste.cookedIDs.contains(meal.id) else { continue }
            seen.insert(meal.id)

            var score = 0
            var reason = Recommendation.Reason.similar
            if let category = taste.favoriteCategory, meal.category == category.rawValue {
                score += 1
                reason = .favoriteCategory(category.title)
            }
            if let area = meal.area, !area.isEmpty, area == current.area {
                score += 2
                reason = .sameCuisine(area)
            }
            if let area = meal.area, taste.likedAreas.contains(area) {
                score += 3
                reason = .likedCuisine(area)
            }
            scored.append((Recommendation(meal: meal, reason: reason), score, order))
        }

        return scored
            .sorted { $0.score != $1.score ? $0.score > $1.score : $0.order < $1.order }
            .prefix(limit)
            .map(\.recommendation)
    }

    /// Categories whose meals are loaded as candidates: the open meal's category
    /// and the favorite category from the profile.
    static func candidateCategories(for current: MealSummary, favorite: MealCategory?) -> [MealCategory] {
        var categories: [MealCategory] = []
        if let category = current.category.flatMap(MealCategory.init(rawValue:)) {
            categories.append(category)
        }
        if let favorite, !categories.contains(favorite) {
            categories.append(favorite)
        }
        return categories.isEmpty ? [.chicken] : categories
    }
}
