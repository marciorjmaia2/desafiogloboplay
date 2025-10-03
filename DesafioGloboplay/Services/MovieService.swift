import Foundation

enum MovieServiceError: Error {
    case invalidURL
    case invalidResponse
    case decodingError
}

class MovieService {
    private let apiKey = "f7b3669abadb8fcb5fdfc1c782d4c3a9"
    private let baseURL = "https://api.themoviedb.org/3"

    private func fetchData<T: Decodable>(_ urlString: String, type: T.Type) async throws -> T {
        guard let url = URL(string: urlString) else {
            throw MovieServiceError.invalidURL
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw MovieServiceError.invalidResponse
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw MovieServiceError.decodingError
        }
    }

    func fetchGenres() async throws -> [Genre] {
        let urlString = "\(baseURL)/genre/movie/list?api_key=\(apiKey)&language=pt-BR"
        let response: GenreResponse = try await fetchData(urlString, type: GenreResponse.self)
        return response.genres
    }

    func fetchMoviesByGenre(genreId: Int) async throws -> [Movie] {
        let urlString = "\(baseURL)/discover/movie?api_key=\(apiKey)&language=pt-BR&with_genres=\(genreId)"
        let response: MovieResponse = try await fetchData(urlString, type: MovieResponse.self)
        return response.results
    }

    func fetchSimilarMovies(movieId: Int) async throws -> [Movie] {
        let urlString = "\(baseURL)/movie/\(movieId)/similar?api_key=\(apiKey)&language=pt-BR&page=1"
        let response: MovieResponse = try await fetchData(urlString, type: MovieResponse.self)
        return response.results
    }

    func fetchCredits(movieId: Int) async throws -> CreditsResponse {
        let urlString = "\(baseURL)/movie/\(movieId)/credits?api_key=\(apiKey)&language=pt-BR"
        return try await fetchData(urlString, type: CreditsResponse.self)
    }

    func fetchMovieDetails(movieId: Int) async throws -> MovieDetailResponse {
        let urlString = "\(baseURL)/movie/\(movieId)?api_key=\(apiKey)&language=pt-BR"
        return try await fetchData(urlString, type: MovieDetailResponse.self)
    }

    func searchMovies(query: String, page: Int = 1) async throws -> [Movie] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let urlString = "\(baseURL)/search/movie?api_key=\(apiKey)&language=pt-BR&query=\(q)&page=\(page)&include_adult=false"
        let response: MovieResponse = try await fetchData(urlString, type: MovieResponse.self)
        return response.results
    }
}

