import Foundation

/// ViewModel que gerencia os dados de um filme específico, detalhando informações, elenco, países, gêneros e filmes similares.
class MovieDetailViewModel {
    
    // MARK: - Dados do filme
    private let movie: Movie
    private let similarMovies: [Movie]
    private let genres: [Genre]
    private let credits: CreditsResponse
    private let details: MovieDetailResponse
    
    /// Inicializa o ViewModel com todos os dados necessários
    init(movie: Movie, similarMovies: [Movie], genres: [Genre], credits: CreditsResponse, details: MovieDetailResponse) {
        self.movie = movie
        self.similarMovies = similarMovies
        self.genres = genres
        self.credits = credits
        self.details = details
    }
    
    // MARK: - Propriedades básicas do filme
    var title: String { movie.title }             // Título do filme
    var overview: String { movie.overview }       // Resumo do filme
    
    /// URL da imagem do poster
    var posterURL: URL? {
        guard let path = movie.posterPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w500\(path)")
    }
    
    /// URL da imagem do poster para fundo borrado (pode ser outra resolução)
    var blurPosterURL: URL? {
        posterURL
    }
    
    /// Retorna os nomes dos gêneros separados por vírgula
    var genreNames: String {
        guard let ids = movie.genreIDs else { return "-" }
        return genres.filter { ids.contains($0.id) }
                     .map { $0.name }
                     .joined(separator: ", ")
    }
    
    /// Data de lançamento formatada no padrão brasileiro
    var releaseDateBR: String {
        guard let releaseDate = movie.releaseDate else { return "N/A" }
        let formatterIn = DateFormatter()
        formatterIn.dateFormat = "yyyy-MM-dd"
        let formatterOut = DateFormatter()
        formatterOut.dateFormat = "dd/MM/yyyy"
        if let date = formatterIn.date(from: releaseDate) {
            return formatterOut.string(from: date)
        }
        return releaseDate
    }
    
    // MARK: - Diretor, elenco e país
    var director: String {
        credits.crew.first(where: { $0.job == "Director" })?.name ?? "-"
    }
    
    var directorText: String { "Direção: \(director)" }
    
    var cast: String {
        credits.cast.prefix(5).compactMap { $0.name }.joined(separator: ", ")
    }
    
    var castText: String { "Elenco: \(cast)" }
    
    var countries: String {
        details.productionCountries.map { $0.name }.joined(separator: ", ")
    }
    
    var countryText: String { "País: \(countries)" }
    
    // MARK: - Filmes similares
    var similar: [Movie] { similarMovies }
    
    // MARK: - Texto completo de detalhes do filme
    var detailsText: String {
        """
        Título Original: \(title)
        Gênero: \(genreNames)
        Ano de produção: \(releaseDateBR)
        \(directorText)
        \(castText)
        \(countryText)
        """
    }
    
    // MARK: - Favoritos
    var isFavorite: Bool {
        FavoritesManager.shared.isFavorite(movie: movie)
    }
    
    /// Alterna entre adicionar e remover dos favoritos
    func toggleFavorite() {
        if isFavorite {
            FavoritesManager.shared.removeFavorite(movie: movie)
        } else {
            FavoritesManager.shared.addFavorite(movie: movie)
        }
    }
}

