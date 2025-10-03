import Foundation

enum MovieServiceError: Error {
    case invalidURL
    case invalidResponse
    case decodingError
}

class MovieService {
    private let apiKey = "f7b3669abadb8fcb5fdfc1c782d4c3a9"
    private let baseURL = "https://api.themoviedb.org/3"

    // Função genérica com async/await
    private func fetchData<T: Decodable>(_ urlString: String, type: T.Type) async throws -> T {
        guard let url = URL(string: urlString) else { //Converte urlString em URL
            throw MovieServiceError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url) //faz requisiçao

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw MovieServiceError.invalidResponse
        }

        do {
            return try JSONDecoder().decode(T.self, from: data) //Tenta decodificar o JSON em um objeto Swift
        } catch {
            throw MovieServiceError.decodingError
        }
    }

    // Buscar lista de gêneros
    func fetchGenres() async throws -> [Genre] {
        let urlString = "\(baseURL)/genre/movie/list?api_key=\(apiKey)&language=pt-BR"
        let response: GenreResponse = try await fetchData(urlString, type: GenreResponse.self)
        return response.genres
    }

    // Buscar filmes por gênero
    func fetchMoviesByGenre(genreId: Int) async throws -> [Movie] {
        let urlString = "\(baseURL)/discover/movie?api_key=\(apiKey)&language=pt-BR&with_genres=\(genreId)"
        let response: MovieResponse = try await fetchData(urlString, type: MovieResponse.self)
        return response.results
    }

    // Buscar filmes similares
    func fetchSimilarMovies(movieId: Int) async throws -> [Movie] {
        let urlString = "\(baseURL)/movie/\(movieId)/similar?api_key=\(apiKey)&language=pt-BR&page=1"
        let response: MovieResponse = try await fetchData(urlString, type: MovieResponse.self)
        return response.results
    }

    // Buscar créditos (diretor, elenco, etc)
    func fetchCredits(movieId: Int) async throws -> CreditsResponse {
        let urlString = "\(baseURL)/movie/\(movieId)/credits?api_key=\(apiKey)&language=pt-BR"
        return try await fetchData(urlString, type: CreditsResponse.self)
    }

    // MARK: - Buscar detalhes do filme (inclui países de produção)
    func fetchMovieDetails(movieId: Int) async throws -> MovieDetailResponse {
        let urlString = "\(baseURL)/movie/\(movieId)?api_key=\(apiKey)&language=pt-BR"
        return try await fetchData(urlString, type: MovieDetailResponse.self)
    }
}

