import Foundation

/// Loads candidate meals from the API and ranks them with `RecommendationEngine`.
struct RecommendationLoader {
    let service: MealService

    /// Failed category requests are skipped, so one bad request doesn't hide the whole list.
    func recommendations(for current: MealSummary, taste: TasteProfile) async -> [Recommendation] {
        var candidates: [MealSummary] = []
        for category in RecommendationEngine.candidateCategories(for: current, favorite: taste.favoriteCategory) {
            if let meals = try? await service.fetchMeals(in: category) {
                candidates += meals
            }
        }
        return RecommendationEngine.recommend(from: candidates, for: current, taste: taste)
    }
}
