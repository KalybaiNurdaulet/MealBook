import Foundation
import SwiftData

/// Ingredient checklists and the shopping list. Every change is saved immediately.
struct ShoppingListStore {
    /// Kept so the container lives as long as the store (see `UserRecipeStore`).
    private let container: ModelContainer
    private let context: ModelContext

    @MainActor
    init(container: ModelContainer) {
        self.container = container
        context = container.mainContext
    }

    // MARK: - Meal checklist

    /// Names of the meal's ingredients the user crossed out.
    func checkedNames(for recipeID: String) throws -> Set<String> {
        Set(try items(for: recipeID).filter(\.isChecked).map(\.name))
    }

    /// Crosses an ingredient out or back in. Returns the new state.
    @discardableResult
    func toggleChecked(_ ingredient: Ingredient, of recipe: MealSummary) throws -> Bool {
        let item = try item(for: ingredient, of: recipe)
        item.isChecked.toggle()
        try context.save()
        return item.isChecked
    }

    /// Puts every ingredient that is not crossed out on the shopping list.
    /// - Returns: how many ingredients are now on the list for this meal.
    @discardableResult
    func addMissing(_ ingredients: [Ingredient], of recipe: MealSummary) throws -> Int {
        var count = 0
        for ingredient in ingredients {
            let item = try item(for: ingredient, of: recipe)
            if !item.isChecked {
                item.isInCart = true
                count += 1
            }
        }
        try context.save()
        return count
    }

    func cartCount(for recipeID: String) throws -> Int {
        try items(for: recipeID).filter { $0.isInCart && !$0.isChecked }.count
    }

    // MARK: - Shopping list

    func cartItems() throws -> [IngredientItem] {
        try context.fetch(FetchDescriptor<IngredientItem>(predicate: #Predicate { $0.isInCart }))
    }

    func toggleBought(_ item: IngredientItem) throws {
        item.isChecked.toggle()
        try context.save()
    }

    func removeFromCart(_ item: IngredientItem) throws {
        item.isInCart = false
        try context.save()
    }

    /// Removes everything already bought from the shopping list.
    func clearBought() throws {
        for item in try cartItems() where item.isChecked {
            item.isInCart = false
        }
        try context.save()
    }

    func deleteAll() throws {
        try context.delete(model: IngredientItem.self)
        try context.save()
    }

    // MARK: - Private

    private func items(for recipeID: String) throws -> [IngredientItem] {
        try context.fetch(FetchDescriptor<IngredientItem>(predicate: #Predicate { $0.recipeID == recipeID }))
    }

    private func item(for ingredient: Ingredient, of recipe: MealSummary) throws -> IngredientItem {
        if let existing = try items(for: recipe.id).first(where: { $0.name == ingredient.name }) {
            existing.measure = ingredient.measure
            return existing
        }
        let item = IngredientItem(ingredient: ingredient, recipe: recipe)
        context.insert(item)
        return item
    }
}

// MARK: - Sections

/// The shopping list grouped by meal for the table view.
struct ShoppingListSection {
    let recipeID: String
    let recipeName: String
    let items: [IngredientItem]

    /// Groups items by meal; meals sorted by name, items in recipe order
    /// with crossed-out ones moved to the bottom.
    static func make(from items: [IngredientItem]) -> [ShoppingListSection] {
        Dictionary(grouping: items, by: \.recipeID)
            .map { recipeID, items in
                let sorted = items.sorted {
                    $0.isChecked != $1.isChecked ? !$0.isChecked : $0.createdAt < $1.createdAt
                }
                return ShoppingListSection(recipeID: recipeID, recipeName: items.first?.recipeName ?? "", items: sorted)
            }
            .sorted { $0.recipeName.localizedStandardCompare($1.recipeName) == .orderedAscending }
    }
}
