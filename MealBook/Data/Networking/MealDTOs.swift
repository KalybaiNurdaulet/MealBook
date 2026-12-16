import Foundation

// MARK: - List (filter.php)

/// `{"meals": [...]}`. TheMealDB returns `"meals": null` when nothing matches.
struct MealListResponse: Decodable {
    let meals: [MealSummaryDTO]?
}

struct MealSummaryDTO: Decodable {
    let id: String
    let name: String
    let area: String?
    let thumbnail: String?

    enum CodingKeys: String, CodingKey {
        case id = "idMeal"
        case name = "strMeal"
        case area = "strArea"
        case thumbnail = "strMealThumb"
    }

    func toDomain(category: MealCategory) -> MealSummary {
        MealSummary(
            id: id,
            name: name,
            area: area,
            category: category.rawValue,
            thumbnailURL: thumbnail.flatMap(URL.init(string:))
        )
    }
}

// MARK: - Detail (lookup.php)

struct MealDetailResponse: Decodable {
    let meals: [MealDetailDTO]?
}

struct MealDetailDTO: Decodable {
    let id: String
    let name: String
    let category: String?
    let area: String?
    let instructions: String?
    let thumbnail: String?
    let ingredients: [Ingredient]

    enum CodingKeys: String, CodingKey {
        case id = "idMeal"
        case name = "strMeal"
        case category = "strCategory"
        case area = "strArea"
        case instructions = "strInstructions"
        case thumbnail = "strMealThumb"
    }

    /// The API stores ingredients as `strIngredient1...20` / `strMeasure1...20`,
    /// so these keys are built at runtime.
    private struct NumberedKey: CodingKey {
        let stringValue: String
        let intValue: Int? = nil

        init(stringValue: String) {
            self.stringValue = stringValue
        }

        init?(intValue: Int) {
            return nil
        }
    }

    private static let maxIngredients = 20

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        category = try container.decodeIfPresent(String.self, forKey: .category)
        area = try container.decodeIfPresent(String.self, forKey: .area)
        instructions = try container.decodeIfPresent(String.self, forKey: .instructions)
        thumbnail = try container.decodeIfPresent(String.self, forKey: .thumbnail)

        let numbered = try decoder.container(keyedBy: NumberedKey.self)
        var ingredients: [Ingredient] = []
        for index in 1...Self.maxIngredients {
            let name = try numbered.decodeIfPresent(String.self, forKey: NumberedKey(stringValue: "strIngredient\(index)")) ?? ""
            let measure = try numbered.decodeIfPresent(String.self, forKey: NumberedKey(stringValue: "strMeasure\(index)")) ?? ""
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else { continue }
            ingredients.append(Ingredient(
                name: trimmedName.prefix(1).uppercased() + trimmedName.dropFirst(),
                measure: measure.trimmingCharacters(in: .whitespacesAndNewlines)
            ))
        }
        self.ingredients = ingredients
    }

    /// - Parameter curatedSteps: hand-written steps that replace the parsed ones, if any.
    func toDomain(curatedSteps: [CookingStep]?) -> Meal {
        let instructions = instructions ?? ""
        return Meal(
            id: id,
            name: name,
            category: category ?? "",
            area: area ?? "",
            instructions: instructions.trimmingCharacters(in: .whitespacesAndNewlines),
            thumbnailURL: thumbnail.flatMap(URL.init(string:)),
            ingredients: ingredients,
            steps: curatedSteps ?? CookingStepsParser.steps(from: instructions)
        )
    }
}
