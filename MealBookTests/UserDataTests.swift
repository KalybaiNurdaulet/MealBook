import Foundation
import SwiftData
import Testing
@testable import MealBook

@MainActor
struct UserDataTests {
    private let teriyaki = MealSummary(
        id: "52772",
        name: "Teriyaki Chicken Casserole",
        area: "Japanese",
        category: "Chicken",
        thumbnailURL: URL(string: "https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg")
    )

    private func makeStore(url: URL? = nil) throws -> UserRecipeStore {
        let schema = Schema([RecipeUserData.self])
        let configuration = if let url {
            ModelConfiguration(schema: schema, url: url)
        } else {
            ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        }
        return UserRecipeStore(container: try ModelContainer(for: schema, configurations: configuration))
    }

    @Test func toggleFavoriteFlipsFlag() throws {
        let store = try makeStore()
        #expect(try !store.isFavorite(teriyaki.id))
        #expect(try store.toggleFavorite(for: teriyaki))
        #expect(try store.isFavorite(teriyaki.id))
        #expect(try !store.toggleFavorite(for: teriyaki))
    }

    @Test func savingReviewStoresAllFields() throws {
        let store = try makeStore()
        try store.saveReview(Review(rating: 4, isCooked: true, note: "  Less sugar next time…  "), for: teriyaki)
        #expect(try store.review(for: teriyaki.id) == Review(rating: 4, isCooked: true, note: "Less sugar next time…"))
        #expect(try store.ratingsByRecipeID() == [teriyaki.id: 4])
    }

    @Test func reviewDoesNotResetFavorite() throws {
        let store = try makeStore()
        try store.toggleFavorite(for: teriyaki)
        try store.saveReview(Review(rating: 5, isCooked: false, note: ""), for: teriyaki)
        #expect(try store.isFavorite(teriyaki.id))
        #expect(try store.review(for: teriyaki.id).isCooked == false)
    }

    @Test func snapshotIsKeptForProfileLists() throws {
        let store = try makeStore()
        try store.toggleFavorite(for: teriyaki)
        let entry = try #require(try store.entry(for: teriyaki.id))
        #expect(entry.summary == teriyaki)
    }

    @Test func userDataSurvivesReopeningTheStore() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("store")
        defer { try? FileManager.default.removeItem(at: url) }

        do {
            let store = try makeStore(url: url)
            try store.toggleFavorite(for: teriyaki)
            try store.saveReview(Review(rating: 3, isCooked: true, note: "Add chilli"), for: teriyaki)
        }

        let reopened = try makeStore(url: url)
        #expect(try reopened.isFavorite(teriyaki.id))
        #expect(try reopened.review(for: teriyaki.id) == Review(rating: 3, isCooked: true, note: "Add chilli"))
    }

    @Test func collectionsFilterAndCount() throws {
        let store = try makeStore()
        let pancakes = MealSummary(id: "x", name: "Pancakes", area: "American", category: "Dessert", thumbnailURL: nil)
        try store.toggleFavorite(for: teriyaki)
        try store.saveReview(Review(rating: nil, isCooked: true, note: ""), for: pancakes)

        let all = try store.allEntries()
        #expect(UserCollections.entries(.favorites, from: all).map(\.recipeID) == [teriyaki.id])
        #expect(UserCollections.entries(.cooked, from: all).map(\.recipeID) == ["x"])
        #expect(UserCollections.count(.cooked, in: all) == 1)
    }
}

struct ReviewTests {
    @Test(arguments: [(0, nil), (-1, nil), (1, 1), (5, 5), (9, 5)] as [(Int, Int?)])
    func ratingIsNormalized(input: Int, expected: Int?) {
        #expect(Review(rating: input, isCooked: false, note: "").rating == expected)
    }

    @Test func starsText() {
        #expect(Review.starsText(for: 4) == "★★★★☆")
        #expect(Review.starsText(for: 0) == "☆☆☆☆☆")
        #expect(Review.starsText(for: 7) == "★★★★★")
    }

    @Test func finishingCookingMarksCookedAndSavesNewRating() {
        let before = Review(rating: 2, isCooked: false, note: "Less sugar")
        #expect(before.finishedCooking(rating: 5) == Review(rating: 5, isCooked: true, note: "Less sugar"))
    }

    @Test func finishingCookingWithoutRatingKeepsOldRating() {
        let before = Review(rating: 3, isCooked: false, note: "")
        #expect(before.finishedCooking(rating: nil) == Review(rating: 3, isCooked: true, note: ""))
        #expect(Review.empty.finishedCooking(rating: 0) == Review(rating: nil, isCooked: true, note: ""))
    }

    @Test func emptyReviewIsNotCooked() {
        #expect(Review.empty.isCooked == false)
        #expect(Review.empty.rating == nil)
    }
}
