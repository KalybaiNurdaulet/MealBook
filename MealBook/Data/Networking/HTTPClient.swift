import Foundation

/// Thin wrapper around URLSession that loads a URL and decodes JSON.
struct HTTPClient {
    var session: URLSession = .shared

    func get<Response: Decodable>(_ url: URL?, as type: Response.Type) async throws -> Response {
        guard let url else { throw APIError.invalidURL }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(from: url)
        } catch {
            throw APIError.noConnection
        }

        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw APIError.badStatus(http.statusCode)
        }

        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw APIError.decoding
        }
    }
}
