import Foundation

/// How hard a meal is to cook.
enum Difficulty: Equatable {
    case easy
    case medium
    case hard

    var title: String {
        switch self {
        case .easy: String(localized: "Easy")
        case .medium: String(localized: "Medium")
        case .hard: String(localized: "Hard")
        }
    }
}

/// Estimated total time and difficulty of a meal.
///
/// TheMealDB has no time or difficulty fields, so both are estimated from the recipe:
/// - time = times written in the steps + preparation (2 min per ingredient, at least 10)
///   + 3 min for every step without a written time, rounded up to 5 minutes;
/// - difficulty = ingredients + 2 × steps: up to 18 is easy, up to 30 medium, above that hard.
struct MealEstimate: Equatable {
    let totalMinutes: Int
    let difficulty: Difficulty

    init(totalMinutes: Int, difficulty: Difficulty) {
        self.totalMinutes = totalMinutes
        self.difficulty = difficulty
    }

    init(ingredientCount: Int, steps: [CookingStep]) {
        let writtenTimes = steps.map { CookingDuration.minutes(in: $0.text) }
        let writtenMinutes = writtenTimes.flatMap { $0 }.reduce(0, +)
        let stepsWithoutTime = writtenTimes.filter(\.isEmpty).count
        let preparation = max(10, ingredientCount * 2)
        let raw = writtenMinutes + preparation + stepsWithoutTime * 3
        totalMinutes = Int((Double(raw) / 5).rounded(.up)) * 5

        let score = ingredientCount + 2 * steps.count
        switch score {
        case ...18: difficulty = .easy
        case ...30: difficulty = .medium
        default: difficulty = .hard
        }
    }

    /// "~55 min" or "~1 h 30 min".
    var timeText: String {
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours == 0 { return String(localized: "~\(minutes) min") }
        if minutes == 0 { return String(localized: "~\(hours) h") }
        return String(localized: "~\(hours) h \(minutes) min")
    }
}

extension Meal {
    var estimate: MealEstimate {
        MealEstimate(ingredientCount: ingredients.count, steps: steps)
    }
}
