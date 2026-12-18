import Foundation
import SwiftData
import Testing
@testable import MealBook

// MARK: - Cooking time parsing

struct CookingDurationTests {
    @Test(arguments: [
        ("Pour the sauce over the chicken and bake for 25 minutes until cooked through.", [25]),
        ("Simmer 20 to 25 mins.", [25]),
        ("Bake 1 hour, then rest 10 minutes.", [60, 10]),
        ("Slow cook for 2 hrs.", [120]),
        ("Shred the cooked chicken with two forks.", []),
    ])
    func findsMinutesInText(text: String, expected: [Int]) {
        #expect(CookingDuration.minutes(in: text) == expected)
    }

    @Test func timerUsesFirstTimeInSeconds() {
        #expect(CookingDuration.timerSeconds(in: "Bake for 25 minutes, rest 5 minutes") == 1500)
        #expect(CookingDuration.timerSeconds(in: "Serve warm.") == nil)
    }
}

// MARK: - Time and difficulty estimate

struct MealEstimateTests {
    private func steps(_ texts: [String]) -> [CookingStep] {
        texts.enumerated().map { CookingStep(number: $0.offset + 1, text: $0.element) }
    }

    @Test func teriyakiEstimate() {
        // 25 written minutes + 18 prep (9 ingredients) + 4 steps × 3 = 55 → medium (9 + 10 = 19).
        let estimate = MealEstimate(ingredientCount: 9, steps: steps([
            "Simmer the sauce.", "Bake for 25 minutes.", "Shred.", "Toss.", "Serve.",
        ]))
        #expect(estimate == MealEstimate(totalMinutes: 55, difficulty: .medium))
        #expect(estimate.timeText == "~55 min")
    }

    @Test func smallRecipeIsEasyWithMinimumPrep() {
        let estimate = MealEstimate(ingredientCount: 3, steps: steps(["Mix.", "Fry for 4 minutes."]))
        // 4 + 10 (minimum prep) + 3 = 17 → rounded up to 20; score 3 + 4 = 7.
        #expect(estimate == MealEstimate(totalMinutes: 20, difficulty: .easy))
    }

    @Test func bigRecipeIsHardAndShowsHours() {
        let estimate = MealEstimate(ingredientCount: 15, steps: steps(Array(repeating: "Bake 10 minutes.", count: 9)))
        // 90 + 30 prep = 120; score 15 + 18 = 33.
        #expect(estimate == MealEstimate(totalMinutes: 120, difficulty: .hard))
        #expect(estimate.timeText == "~2 h")
    }
}

// MARK: - Step timer

struct CountdownTimerTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    @Test func runsPausesResumesAndFinishes() {
        var timer = CountdownTimer(duration: 60)
        #expect(timer.remaining(at: start) == 60)

        timer.start(at: start)
        #expect(timer.remaining(at: start.addingTimeInterval(20)) == 40)

        timer.pause(at: start.addingTimeInterval(20))
        #expect(timer.remaining(at: start.addingTimeInterval(500)) == 40, "Paused time doesn't count")

        timer.start(at: start.addingTimeInterval(100))
        #expect(timer.update(at: start.addingTimeInterval(130)) == false)
        #expect(timer.update(at: start.addingTimeInterval(140)) == true, "Finishes exactly once")
        #expect(timer.state == .finished)
        #expect(timer.update(at: start.addingTimeInterval(150)) == false)

        timer.reset()
        #expect(timer.state == .idle)
        #expect(timer.remaining(at: start) == 60)
    }

    @Test func formatsTime() {
        #expect(CountdownTimer.format(1500) == "25:00")
        #expect(CountdownTimer.format(4.2) == "0:05")
        #expect(CountdownTimer.format(3900) == "1:05:00")
    }
}

// MARK: - Profile

struct UserProfileTests {
    @Test func nameValidation() {
        #expect(UserProfile.isValidName("Nurdaulet"))
        #expect(!UserProfile.isValidName("   "))
        #expect(!UserProfile.isValidName(String(repeating: "a", count: 41)))
    }

    @Test func profileStoreRoundTrip() throws {
        let suite = "MealBookTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ProfileStore(defaults: defaults)
        #expect(store.load() == .default)

        try store.save(UserProfile(name: "  Nurdaulet ", about: " Loves spicy food ", favoriteCategory: .seafood))
        #expect(store.load() == UserProfile(name: "Nurdaulet", about: "Loves spicy food", favoriteCategory: .seafood))

        store.reset()
        #expect(store.load() == .default)
    }
}

// MARK: - Recommendations

struct RecommendationEngineTests {
    private func meal(_ id: String, area: String, category: String = "Chicken") -> MealSummary {
        MealSummary(id: id, name: "Meal \(id)", area: area, category: category, thumbnailURL: nil)
    }

    @Test func skipsCurrentCookedAndDuplicates() {
        let current = meal("1", area: "Japanese")
        let result = RecommendationEngine.recommend(
            from: [current, meal("2", area: "Indian"), meal("2", area: "Indian"), meal("3", area: "Thai")],
            for: current,
            taste: TasteProfile(cookedIDs: ["3"])
        )
        #expect(result.map(\.meal.id) == ["2"])
    }

    @Test func ranksLikedCuisineThenSameCuisineThenApiOrder() {
        let current = meal("1", area: "Japanese")
        let result = RecommendationEngine.recommend(
            from: [meal("2", area: "British"), meal("3", area: "Japanese"), meal("4", area: "Indian"), meal("5", area: "Thai")],
            for: current,
            taste: TasteProfile(likedAreas: ["Indian"])
        )
        #expect(result.map(\.meal.id) == ["4", "3", "2", "5"])
        #expect(result[0].reason == .likedCuisine("Indian"))
        #expect(result[1].reason == .sameCuisine("Japanese"))
        #expect(result[2].reason == .similar)
    }

    @Test func favoriteCategoryCountsAndLimitApplies() {
        let current = meal("1", area: "Japanese")
        let candidates = [meal("2", area: "British", category: "Chicken"), meal("3", area: "British", category: "Seafood")]
        let result = RecommendationEngine.recommend(
            from: candidates, for: current, taste: TasteProfile(favoriteCategory: .seafood), limit: 1
        )
        #expect(result.map(\.meal.id) == ["3"])
        #expect(result[0].reason == .favoriteCategory("Seafood"))
    }

    @Test func candidateCategories() {
        let chicken = meal("1", area: "Japanese", category: "Chicken")
        #expect(RecommendationEngine.candidateCategories(for: chicken, favorite: .dessert) == [.chicken, .dessert])
        #expect(RecommendationEngine.candidateCategories(for: chicken, favorite: .chicken) == [.chicken])
        let other = meal("2", area: "", category: "Miscellaneous")
        #expect(RecommendationEngine.candidateCategories(for: other, favorite: nil) == [.chicken])
    }
}

// MARK: - Ingredient checklist and shopping list

@MainActor
struct ShoppingListTests {
    private let teriyaki = MealSummary(id: "52772", name: "Teriyaki Chicken Casserole", area: "Japanese", category: "Chicken", thumbnailURL: nil)
    private let pancakes = MealSummary(id: "p", name: "Apple Pancakes", area: "American", category: "Dessert", thumbnailURL: nil)
    private let ingredients = [
        Ingredient(name: "Soy sauce", measure: "3/4 cup"),
        Ingredient(name: "Water", measure: "1/2 cup"),
        Ingredient(name: "Brown rice", measure: "3 cups"),
    ]

    private func makeStore() throws -> ShoppingListStore {
        let schema = Schema([RecipeUserData.self, IngredientItem.self])
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
        return ShoppingListStore(container: container)
    }

    @Test func crossedOutIngredientsAreNotAddedToCart() throws {
        let store = try makeStore()
        #expect(try store.toggleChecked(ingredients[0], of: teriyaki))
        #expect(try store.checkedNames(for: teriyaki.id) == ["Soy sauce"])

        #expect(try store.addMissing(ingredients, of: teriyaki) == 2)
        #expect(try Set(store.cartItems().map(\.name)) == ["Water", "Brown rice"])
        #expect(try store.cartCount(for: teriyaki.id) == 2)

        // Adding again doesn't create duplicates.
        try store.addMissing(ingredients, of: teriyaki)
        #expect(try store.cartItems().count == 2)
    }

    @Test func boughtItemsAreCrossedOutAndCleared() throws {
        let store = try makeStore()
        try store.addMissing(ingredients, of: teriyaki)
        let water = try #require(try store.cartItems().first { $0.name == "Water" })

        try store.toggleBought(water)
        #expect(try store.checkedNames(for: teriyaki.id) == ["Water"], "Bought counts as 'have it' on the recipe")
        #expect(try store.cartCount(for: teriyaki.id) == 2)

        try store.clearBought()
        #expect(try Set(store.cartItems().map(\.name)) == ["Soy sauce", "Brown rice"])

        let rice = try #require(try store.cartItems().first { $0.name == "Brown rice" })
        try store.removeFromCart(rice)
        #expect(try store.cartItems().map(\.name) == ["Soy sauce"])
    }

    @Test func sectionsGroupByDishSortedByNameWithBoughtLast() throws {
        let store = try makeStore()
        try store.addMissing(ingredients, of: teriyaki)
        try store.addMissing([Ingredient(name: "Flour", measure: "100 g")], of: pancakes)
        let soy = try #require(try store.cartItems().first { $0.name == "Soy sauce" })
        try store.toggleBought(soy)

        let sections = ShoppingListSection.make(from: try store.cartItems())
        #expect(sections.map(\.recipeName) == ["Apple Pancakes", "Teriyaki Chicken Casserole"])
        #expect(sections[1].items.last?.name == "Soy sauce")
    }

    @Test func cartButtonStates() {
        #expect(CartButtonState(missing: 0, inCart: 0).isEnabled == false)
        #expect(CartButtonState(missing: 3, inCart: 0) == CartButtonState(missing: 3, inCart: 1))
        #expect(CartButtonState(missing: 3, inCart: 0).isEnabled)
        #expect(CartButtonState(missing: 3, inCart: 3).isEnabled == false)
    }
}
