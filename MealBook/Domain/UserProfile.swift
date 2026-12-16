import Foundation

/// The user's editable profile. Stored locally; there are no accounts.
struct UserProfile: Codable, Equatable {
    static let maxNameLength = 40

    var name: String
    var about: String
    /// Used to personalise recommendations; `nil` means "any".
    var favoriteCategory: MealCategory?

    static let `default` = UserProfile(
        name: "Alex Morgan",
        about: String(localized: "Home cook"),
        favoriteCategory: nil
    )

    /// A name is valid when it has visible characters and is not too long.
    static func isValidName(_ name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= maxNameLength
    }

    /// Trims whitespace before saving.
    var cleaned: UserProfile {
        UserProfile(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            about: about.trimmingCharacters(in: .whitespacesAndNewlines),
            favoriteCategory: favoriteCategory
        )
    }
}
