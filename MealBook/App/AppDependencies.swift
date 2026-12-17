import Foundation
import SwiftData
import UIKit

/// Services shared by the screens: where meals come from and where user data is stored.
///
/// Launch arguments (used by UI tests):
/// - `-ui-testing`: read meals from bundled API responses instead of the network.
/// - `-ui-testing-reset`: delete saved user data, the shopping list and the profile on launch.
/// - `-ui-testing-fail-first-load`: the first list request fails, to show the error state.
struct AppDependencies {
    static let offlineArgument = "-ui-testing"
    static let resetArgument = "-ui-testing-reset"
    static let failFirstLoadArgument = "-ui-testing-fail-first-load"

    let mealService: MealService
    let store: UserRecipeStore
    let shoppingList: ShoppingListStore
    let profileStore: ProfileStore

    @MainActor
    static func make(arguments: [String] = ProcessInfo.processInfo.arguments) -> AppDependencies {
        let container = makeModelContainer()
        let store = UserRecipeStore(container: container)
        let shoppingList = ShoppingListStore(container: container)
        let profileStore = ProfileStore()
        if arguments.contains(resetArgument) {
            try? store.deleteAll()
            try? shoppingList.deleteAll()
            profileStore.reset()
        }

        var service: MealService = arguments.contains(offlineArgument) ? BundledMealService() : TheMealDBService()
        if arguments.contains(failFirstLoadArgument) {
            service = FailFirstLoadMealService(base: service)
        }
        return AppDependencies(mealService: service, store: store, shoppingList: shoppingList, profileStore: profileStore)
    }

    /// On-disk store; falls back to memory so the app still launches if the file can't be opened.
    private static func makeModelContainer() -> ModelContainer {
        let schema = Schema([RecipeUserData.self, IngredientItem.self])
        if let container = try? ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema)) {
            return container
        }
        do {
            return try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        } catch {
            fatalError("Unable to create an in-memory SwiftData container: \(error)")
        }
    }
}

// MARK: - Dependency passing

/// A screen that receives `AppDependencies` from the screen that opens it.
protocol DependencyInjectable: AnyObject {
    var dependencies: AppDependencies? { get set }
}

extension UIViewController {
    /// Passes dependencies forward to the destination of a segue, if it accepts them.
    func passDependencies(_ dependencies: AppDependencies?, along segue: UIStoryboardSegue) {
        (segue.destination as? DependencyInjectable)?.dependencies = dependencies
    }

    /// Transparent navigation bar over a photo at the top, regular bar once scrolled.
    func useTransparentNavigationBarAtTop() {
        let transparent = UINavigationBarAppearance()
        transparent.configureWithTransparentBackground()
        navigationItem.scrollEdgeAppearance = transparent
        navigationItem.compactScrollEdgeAppearance = transparent
    }

    /// Shared alert for failed writes to the local store.
    func showSaveErrorAlert() {
        let alert = UIAlertController(
            title: String(localized: "Couldn't save changes"),
            message: String(localized: "Please try again."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
        present(alert, animated: true)
    }
}
