import Foundation
import Testing
@testable import MealBook

struct MealDecodingTests {
    @Test func listResponseUsesCodingKeys() throws {
        let json = """
        {"meals": [{"strMeal": "Teriyaki Chicken Casserole", "idMeal": "52772", "strArea": "Japanese",
                    "strMealThumb": "https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg"}]}
        """
        let response = try JSONDecoder().decode(MealListResponse.self, from: Data(json.utf8))
        let summary = try #require(response.meals?.first).toDomain(category: .chicken)
        #expect(summary.id == "52772")
        #expect(summary.metaText == "Japanese · Chicken")
        #expect(summary.thumbnailURL != nil)
    }

    @Test func nullMealsMeansEmptyList() throws {
        let response = try JSONDecoder().decode(MealListResponse.self, from: Data(#"{"meals": null}"#.utf8))
        #expect(response.meals == nil)
    }

    @Test func detailCollectsNumberedIngredientsAndSkipsBlanks() throws {
        let json = """
        {"meals": [{"idMeal": "1", "strMeal": "Toast", "strCategory": "Breakfast", "strArea": "British",
                    "strInstructions": "Toast the bread.\\r\\nButter it.", "strMealThumb": null,
                    "strIngredient1": "bread", "strMeasure1": "2 slices",
                    "strIngredient2": "butter", "strMeasure2": " 1 tbsp ",
                    "strIngredient3": "", "strMeasure3": "",
                    "strIngredient4": null, "strMeasure4": null}]}
        """
        let dto = try #require(try JSONDecoder().decode(MealDetailResponse.self, from: Data(json.utf8)).meals?.first)
        let meal = dto.toDomain(curatedSteps: nil)
        #expect(meal.ingredients == [
            Ingredient(name: "Bread", measure: "2 slices"),
            Ingredient(name: "Butter", measure: "1 tbsp"),
        ])
        #expect(meal.steps.map(\.text) == ["Toast the bread.", "Butter it."])
    }

    @Test func teriyakiFixtureUsesCuratedFiveSteps() async throws {
        let meal = try await BundledMealService().fetchMeal(id: "52772")
        #expect(meal.name == "Teriyaki Chicken Casserole")
        #expect(meal.ingredients.count == 9)
        #expect(meal.steps.count == 5)
        #expect(meal.steps.map(\.number) == [1, 2, 3, 4, 5])
        #expect(meal.steps[1].text == "Pour the sauce over the chicken and bake for 25 minutes until cooked through.")
    }

    @Test func missingMealThrowsNotFound() async {
        await #expect(throws: APIError.notFound) {
            try await BundledMealService().fetchMeal(id: "does-not-exist")
        }
    }

    @Test func endpointsBuildExpectedURLs() {
        #expect(MealDBEndpoint.mealsInCategory(.seafood).url?.absoluteString
            == "https://www.themealdb.com/api/json/v1/1/filter.php?c=Seafood")
        #expect(MealDBEndpoint.meal(id: "52772").url?.absoluteString
            == "https://www.themealdb.com/api/json/v1/1/lookup.php?i=52772")
    }
}

struct CookingStepsParserTests {
    @Test func splitsLinesAndRemovesHeadingsBulletsAndNumbers() {
        let text = "STEP 1\r\nPreheat the oven.\r\n\r\n* Mix flour and eggs.\r\n3. Bake for 20 minutes."
        #expect(CookingStepsParser.steps(from: text) == [
            CookingStep(number: 1, text: "Preheat the oven."),
            CookingStep(number: 2, text: "Mix flour and eggs."),
            CookingStep(number: 3, text: "Bake for 20 minutes."),
        ])
    }

    @Test func singleParagraphIsSplitIntoSentences() {
        let steps = CookingStepsParser.steps(from: "Whisk the batter. Pour into the pan. Flip and serve.")
        #expect(steps.map(\.text) == ["Whisk the batter.", "Pour into the pan.", "Flip and serve."])
    }

    @Test func emptyInstructionsGiveNoSteps() {
        #expect(CookingStepsParser.steps(from: "  \r\n ").isEmpty)
    }
}
