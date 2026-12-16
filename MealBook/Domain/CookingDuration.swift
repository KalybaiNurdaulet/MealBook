import Foundation

/// Finds cooking times written inside instruction text, e.g. "bake for 25 minutes",
/// "simmer 1 hour", "20 to 25 mins". The API has no duration fields, so this is the
/// only source of times for timers and the total time estimate.
enum CookingDuration {
    /// "25 minutes", "20-25 mins", "1 hour", "2 hrs" (a range uses its upper bound).
    private static let pattern = #"(\d+)(?:\s*(?:-|–|to)\s*(\d+))?\s*(minutes?|mins?|hours?|hrs?)\b"#

    /// All times mentioned in the text, in minutes.
    static func minutes(in text: String) -> [Int] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).compactMap { match in
            guard
                let lowRange = Range(match.range(at: 1), in: text),
                let unitRange = Range(match.range(at: 3), in: text),
                let low = Int(text[lowRange])
            else { return nil }
            let high = Range(match.range(at: 2), in: text).flatMap { Int(text[$0]) }
            let value = max(low, high ?? low)
            let isHours = text[unitRange].lowercased().hasPrefix("h")
            return isHours ? value * 60 : value
        }
    }

    /// The first time mentioned in a step, in seconds, used for the step timer.
    static func timerSeconds(in text: String) -> TimeInterval? {
        minutes(in: text).first.map { TimeInterval($0 * 60) }
    }
}
