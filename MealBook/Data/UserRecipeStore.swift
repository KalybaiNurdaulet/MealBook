import Foundation
import SwiftData

/// Reads and writes the user's favorites, cooked marks, ratings and notes.
/// Every change is saved immediately so it survives the app being terminated.
struct UserRecipeStore {
    /// Kept so the container lives as long as the store: a context whose container
    /// has been released crashes on the next fetch.
    private let container: ModelContainer
    private let context: ModelContext

    @MainActor
    init(container: ModelContainer) {
        self.container = container
        context = container.mainContext
    }

    // MARK: - Reading

    func entry(for recipeID: String) throws -> RecipeUserData? {
        var descriptor = FetchDescriptor<RecipeUserData>(
            predicate: #Predicate { $0.recipeID == recipeID }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    func allEntries() throws -> [RecipeUserData] {
        try context.fetch(FetchDescriptor<RecipeUserData>())
    }

    func review(for recipeID: String) throws -> Review {
        try entry(for: recipeID)?.review ?? .empty
    }

    func isFavorite(_ recipeID: String) throws -> Bool {
        try entry(for: recipeID)?.isFavorite ?? false
    }

    /// Ratings keyed by recipe ID, for showing stars in lists.
    func ratingsByRecipeID() throws -> [String: Int] {
        var ratings: [String: Int] = [:]
        for entry in try allEntries() {
            if let rating = entry.rating { ratings[entry.recipeID] = rating }
        }
        return ratings
    }

    // MARK: - Writing

    /// Toggles the favorite flag and returns the new value.
    @discardableResult
    func toggleFavorite(for summary: MealSummary) throws -> Bool {
        let entry = try entryCreatingIfNeeded(for: summary)
        entry.isFavorite.toggle()
        entry.updatedAt = .now
        try context.save()
        return entry.isFavorite
    }

    func saveReview(_ review: Review, for summary: MealSummary) throws {
        let entry = try entryCreatingIfNeeded(for: summary)
        entry.rating = review.rating
        entry.isCooked = review.isCooked
        entry.note = review.note.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.updatedAt = .now
        try context.save()
    }

    func deleteAll() throws {
        try context.delete(model: RecipeUserData.self)
        try context.save()
    }

    // MARK: - Private

    private func entryCreatingIfNeeded(for summary: MealSummary) throws -> RecipeUserData {
        if let existing = try entry(for: summary.id) {
            existing.updateSnapshot(from: summary)
            return existing
        }
        let entry = RecipeUserData(summary: summary)
        context.insert(entry)
        return entry
    }
}
