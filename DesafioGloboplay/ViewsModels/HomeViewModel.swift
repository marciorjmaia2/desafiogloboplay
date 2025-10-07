import Foundation

@MainActor
class HomeViewModel {
    private let service = MovieService()
    private(set) var genres: [Genre] = []
    private(set) var moviesByGenre: [[Movie]] = []

    // MARK: - Carregar gêneros e filmes
    func fetchGenresAndMovies() async {
        do {
            genres = try await service.fetchGenres()
            moviesByGenre = try await withThrowingTaskGroup(of: [Movie].self) { group in
                for genre in genres {
                    group.addTask {
                        try await self.service.fetchMoviesByGenre(genreId: genre.id)
                    }
                }
                return try await group.reduce(into: []) { $0.append($1) }
            }
        } catch {
            print("❌ Erro ao carregar gêneros e filmes: \(error)")
        }
    }

    // ✅ Novo método compatível com FavoritesViewController
    func getGenres() async -> [Genre] {
        do {
            if genres.isEmpty {
                genres = try await service.fetchGenres()
            }
        } catch {
            print("❌ Erro ao carregar gêneros: \(error)")
        }
        return genres
    }

    // MARK: - Busca
    func searchMovies(query: String) async throws -> [Movie] {
        try await service.searchMovies(query: query)
    }

    // MARK: - CollectionView
    func numberOfSections() -> Int {
        genres.count
    }

    func numberOfItems(in section: Int) -> Int {
        guard section < moviesByGenre.count else { return 0 }
        return moviesByGenre[section].count
    }

    func movieAt(indexPath: IndexPath) -> Movie? {
        guard indexPath.section < moviesByGenre.count,
              indexPath.item < moviesByGenre[indexPath.section].count else {
            return nil
        }
        return moviesByGenre[indexPath.section][indexPath.item]
    }

    func genreName(for section: Int) -> String {
        guard section < genres.count else { return "" }
        return genres[section].name
    }

    // MARK: - Detalhes
    func fetchMovieDetails(for movie: Movie) async throws -> ([Movie], CreditsResponse, MovieDetailResponse) {
        let similar = try await service.fetchSimilarMovies(movieId: movie.id)
        let credits = try await service.fetchCredits(movieId: movie.id)
        let details = try await service.fetchMovieDetails(movieId: movie.id)
        return (similar, credits, details)
    }
}

