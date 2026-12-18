import Foundation

/// The two personal collections shown from Profile.
enum UserCollectionKind: CaseIterable {
    case cooked
    case favorites

    var title: String {
        switch self {
        case .cooked: String(localized: "Cooked dishes")
        case .favorites: String(localized: "Favorites")
        }
    }

    var subtitle: String {
        switch self {
        case .cooked: String(localized: "Your ratings and notes in one place.")
        case .favorites: String(localized: "Recipes you want to come back to.")
        }
    }

    var emptyMessage: String {
        switch self {
        case .cooked: String(localized: "No cooked dishes yet. Finish a recipe in cooking mode with Done to add it here.")
        case .favorites: String(localized: "No favorites yet. Tap the heart on a recipe to save it.")
        }
    }
}

/// Filters and counts persisted user data for the Profile screens.
enum UserCollections {
    /// Entries in the collection, most recently updated first.
    static func entries(_ kind: UserCollectionKind, from all: [RecipeUserData]) -> [RecipeUserData] {
        all
            .filter { entry in
                switch kind {
                case .cooked: entry.isCooked
                case .favorites: entry.isFavorite
                }
            }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    static func count(_ kind: UserCollectionKind, in all: [RecipeUserData]) -> Int {
        entries(kind, from: all).count
    }
}
