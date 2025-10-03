import Foundation

@MainActor
class HomeViewModel {
    
    private(set) var genres: [Genre] = []
    private var moviesByGenre: [Int: [Movie]] = [:]
    private let movieService = MovieService()

    func fetchGenresAndMovies() async {
        do {
            let fetchedGenres = try await movieService.fetchGenres()
            self.genres = fetchedGenres
            
            await withTaskGroup(of: (Int, [Movie]).self) { group in
                for genre in fetchedGenres {
                    group.addTask {
                        do {
                            let movies = try await self.movieService.fetchMoviesByGenre(genreId: genre.id)
                            return (genre.id, movies)
                        } catch {
                            return (genre.id, [])
                        }
                    }
                }
                
                for await (genreId, movies) in group {
                    if !movies.isEmpty {
                        self.moviesByGenre[genreId] = movies
                    }
                }
            }
            self.genres = self.genres.filter { self.moviesByGenre[$0.id] != nil }
            
        } catch {
            print("Erro ao buscar gêneros e filmes: \(error)")
        }
    }
    
    func fetchMovieDetails(for movie: Movie) async throws -> (similar: [Movie], credits: CreditsResponse, details: MovieDetailResponse) {
        async let similarMovies = movieService.fetchSimilarMovies(movieId: movie.id)
        async let credits = movieService.fetchCredits(movieId: movie.id)
        async let details = movieService.fetchMovieDetails(movieId: movie.id)
        
        return try await (similar: similarMovies, credits: credits, details: details)
    }

    func getGenres() async -> [Genre] {
        if !genres.isEmpty {
            return genres
        }
        
        do {
            let fetchedGenres = try await movieService.fetchGenres()
            self.genres = fetchedGenres
            return fetchedGenres
        } catch {
            print("Falha ao buscar gêneros: \(error)")
            return []
        }
    }

    // MARK: - Métodos para a CollectionView
    
    func numberOfSections() -> Int {
        return genres.count
    }
    
    func titleForSection(_ sectionIndex: Int) -> String {
        guard sectionIndex < genres.count else { return "" }
        return genres[sectionIndex].name
    }
    
    func numberOfItems(in section: Int) -> Int {
        guard section < genres.count else { return 0 }
        let genre = genres[section]
        return moviesByGenre[genre.id]?.count ?? 0
    }
    
    func movieAt(indexPath: IndexPath) -> Movie? {
        guard indexPath.section < genres.count else { return nil }
        let genre = genres[indexPath.section]
        guard let movies = moviesByGenre[genre.id], indexPath.item < movies.count else { return nil }
        return movies[indexPath.item]
    }
}
