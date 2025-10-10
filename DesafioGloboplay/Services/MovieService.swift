import Foundation

// MARK: - Tipos de erro da API
enum MovieServiceError: Error {
    case invalidURL        // URL inválida
    case invalidResponse   // Erro na resposta da API
    case decodingError     // Erro ao decodificar o JSON
}

// MARK: - Serviço principal da API
class MovieService {
    private let apiKey = "f7b3669abadb8fcb5fdfc1c782d4c3a9" // Chave da API TMDb
    private let baseURL = "https://api.themoviedb.org/3"     // URL base da API

    // MARK: - Função genérica para requisições HTTP
    private func fetchData<T: Decodable>(_ urlString: String, type: T.Type) async throws -> T {
        guard let url = URL(string: urlString) else { throw MovieServiceError.invalidURL } // Verifica se a URL é válida
        let (data, response) = try await URLSession.shared.data(from: url) // Faz a requisição
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw MovieServiceError.invalidResponse // Verifica se a resposta é válida
        }
        do {
            return try JSONDecoder().decode(T.self, from: data) // Decodifica o JSON no tipo solicitado
        } catch {
            throw MovieServiceError.decodingError // Caso não consiga decodificar
        }
    }

    // MARK: - Gêneros
    func fetchGenres() async throws -> [Genre] {
        let url = "\(baseURL)/genre/movie/list?api_key=\(apiKey)&language=pt-BR" // Endpoint de gêneros
        let response: GenreResponse = try await fetchData(url, type: GenreResponse.self)
        return response.genres // Retorna a lista de gêneros
    }

    // MARK: - Filmes por gênero
    func fetchMoviesByGenre(genreId: Int) async throws -> [Movie] {
        let url = "\(baseURL)/discover/movie?api_key=\(apiKey)&language=pt-BR&with_genres=\(genreId)" // Busca por gênero
        let response: MovieResponse = try await fetchData(url, type: MovieResponse.self)
        return response.results
    }

    // MARK: - Filmes semelhantes
    func fetchSimilarMovies(movieId: Int) async throws -> [Movie] {
        let url = "\(baseURL)/movie/\(movieId)/similar?api_key=\(apiKey)&language=pt-BR&page=1" // Filmes relacionados
        let response: MovieResponse = try await fetchData(url, type: MovieResponse.self)
        return response.results
    }

    // MARK: - Elenco e equipe técnica
    func fetchCredits(movieId: Int) async throws -> CreditsResponse {
        let url = "\(baseURL)/movie/\(movieId)/credits?api_key=\(apiKey)&language=pt-BR" // Endpoint de créditos
        return try await fetchData(url, type: CreditsResponse.self)
    }

    // MARK: - Detalhes do filme
    func fetchMovieDetails(movieId: Int) async throws -> MovieDetailResponse {
        let url = "\(baseURL)/movie/\(movieId)?api_key=\(apiKey)&language=pt-BR" // Detalhes de um filme
        return try await fetchData(url, type: MovieDetailResponse.self)
    }

    // MARK: - Busca por nome
    func searchMovies(query: String, page: Int = 1) async throws -> [Movie] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "" // Escapa caracteres especiais
        let url = "\(baseURL)/search/movie?api_key=\(apiKey)&language=pt-BR&query=\(q)&page=\(page)&include_adult=false"
        let response: MovieResponse = try await fetchData(url, type: MovieResponse.self)
        return response.results
    }

    // MARK: - Vídeos 
    func fetchMovieVideos(movieId: Int) async throws -> [Video] {
        let primaryURL = "\(baseURL)/movie/\(movieId)/videos?api_key=\(apiKey)&language=pt-BR"  // Busca principal em português
        let fallbackURL = "\(baseURL)/movie/\(movieId)/videos?api_key=\(apiKey)&language=en-US" // Busca alternativa em inglês

        print("Buscando trailer para filme ID: \(movieId)")

        do {
            // Primeira tentativa: busca em português
            let response: VideoResponse = try await fetchData(primaryURL, type: VideoResponse.self)
            if !response.results.isEmpty {
                print("Vídeos encontrados (PT-BR): \(response.results.map { $0.name })")
                return response.results
            } else {
                print("Nenhum vídeo em PT-BR")
            }
        } catch {
            print("Erro na busca em PT-BR, tentando fallback em inglês: \(error)")
        }

        // Segunda tentativa: busca em inglês
        let fallbackResponse: VideoResponse = try await fetchData(fallbackURL, type: VideoResponse.self)
        print("Vídeos encontrados (EN): \(fallbackResponse.results.map { $0.name })")
        return fallbackResponse.results
    }
}

