import Foundation

/// Source of meals. View controllers depend on this protocol, never on URLSession directly.
protocol MealService {
    func fetchMeals(in category: MealCategory) async throws -> [MealSummary]
    func fetchMeal(id: String) async throws -> Meal
}

// MARK: - TheMealDB

/// Production implementation backed by TheMealDB REST API.
struct TheMealDBService: MealService {
    var client = HTTPClient()
    var curatedSteps = CuratedStepsCatalog()

    func fetchMeals(in category: MealCategory) async throws -> [MealSummary] {
        let response = try await client.get(MealDBEndpoint.mealsInCategory(category).url, as: MealListResponse.self)
        return (response.meals ?? []).map { $0.toDomain(category: category) }
    }

    func fetchMeal(id: String) async throws -> Meal {
        let response = try await client.get(MealDBEndpoint.meal(id: id).url, as: MealDetailResponse.self)
        guard let dto = response.meals?.first else { throw APIError.notFound }
        return dto.toDomain(curatedSteps: curatedSteps.steps(forMealID: id))
    }
}

// MARK: - Bundled fixtures

/// Offline implementation that reads saved API responses from the app bundle.
/// Used by UI tests so they don't depend on the network.
struct BundledMealService: MealService {
    var bundle: Bundle = .main
    var curatedSteps = CuratedStepsCatalog()

    func fetchMeals(in category: MealCategory) async throws -> [MealSummary] {
        let response = try decode("meals-\(category.rawValue.lowercased())", as: MealListResponse.self)
        return (response?.meals ?? []).map { $0.toDomain(category: category) }
    }

    func fetchMeal(id: String) async throws -> Meal {
        guard let dto = try decode("meal-\(id)", as: MealDetailResponse.self)?.meals?.first else {
            throw APIError.notFound
        }
        return dto.toDomain(curatedSteps: curatedSteps.steps(forMealID: id))
    }

    /// Returns `nil` when there is no fixture with this name.
    private func decode<Response: Decodable>(_ name: String, as type: Response.Type) throws -> Response? {
        guard let url = bundle.url(forResource: name, withExtension: "json") else { return nil }
        do {
            return try JSONDecoder().decode(Response.self, from: Data(contentsOf: url))
        } catch {
            throw APIError.decoding
        }
    }
}

// MARK: - Failing once (UI tests)

/// Fails the first list request, then delegates. Lets UI tests exercise the error + retry flow.
/// A class because the "already failed" flag must be shared between calls (identity).
final class FailFirstLoadMealService: MealService {
    private let base: MealService
    private var hasFailed = false

    init(base: MealService) {
        self.base = base
    }

    func fetchMeals(in category: MealCategory) async throws -> [MealSummary] {
        if !hasFailed {
            hasFailed = true
            throw APIError.noConnection
        }
        return try await base.fetchMeals(in: category)
    }

    func fetchMeal(id: String) async throws -> Meal {
        try await base.fetchMeal(id: id)
    }
}
