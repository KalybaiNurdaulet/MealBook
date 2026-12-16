import Foundation

/// TheMealDB endpoints used by the app. Docs: https://www.themealdb.com/api.php
///
/// "1" in the path is TheMealDB's public test key for development and education,
/// documented on the API page; it is not a private secret.
enum MealDBEndpoint {
    case mealsInCategory(MealCategory)
    case meal(id: String)

    private static let baseURL = "https://www.themealdb.com/api/json/v1/1/"

    var url: URL? {
        var components: URLComponents?
        switch self {
        case .mealsInCategory(let category):
            components = URLComponents(string: Self.baseURL + "filter.php")
            components?.queryItems = [URLQueryItem(name: "c", value: category.rawValue)]
        case .meal(let id):
            components = URLComponents(string: Self.baseURL + "lookup.php")
            components?.queryItems = [URLQueryItem(name: "i", value: id)]
        }
        return components?.url
    }
}
