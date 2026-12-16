import Foundation

/// Saves the user's profile as JSON in UserDefaults (one small value, no need for a database).
struct ProfileStore {
    private static let key = "userProfile"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> UserProfile {
        guard
            let data = defaults.data(forKey: Self.key),
            let profile = try? JSONDecoder().decode(UserProfile.self, from: data)
        else { return .default }
        return profile
    }

    func save(_ profile: UserProfile) throws {
        defaults.set(try JSONEncoder().encode(profile.cleaned), forKey: Self.key)
    }

    func reset() {
        defaults.removeObject(forKey: Self.key)
    }
}
