import Foundation

/// Hand-written cooking steps for selected meals, bundled in `curated_steps.json`.
///
/// TheMealDB has no step list, only one instruction text. For the demo recipe
/// (Teriyaki Chicken Casserole) the app uses the five steps from the MealBook design;
/// every other meal gets steps parsed from the API text.
struct CuratedStepsCatalog {
    private let stepsByMealID: [String: [String]]

    init(bundle: Bundle = .main, resourceName: String = "curated_steps") {
        guard
            let url = bundle.url(forResource: resourceName, withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let decoded = try? JSONDecoder().decode([String: [String]].self, from: data)
        else {
            stepsByMealID = [:]
            return
        }
        stepsByMealID = decoded
    }

    func steps(forMealID id: String) -> [CookingStep]? {
        guard let texts = stepsByMealID[id], !texts.isEmpty else { return nil }
        return texts.enumerated().map { CookingStep(number: $0.offset + 1, text: $0.element) }
    }
}
