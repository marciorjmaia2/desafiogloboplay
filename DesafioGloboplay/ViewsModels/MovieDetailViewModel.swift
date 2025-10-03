import Foundation

class MovieDetailViewModel {
    private let movie: Movie
    private let similarMovies: [Movie]
    private let genres: [Genre]
    private let credits: CreditsResponse
    private let details: MovieDetailResponse

    init(movie: Movie, similarMovies: [Movie], genres: [Genre], credits: CreditsResponse, details: MovieDetailResponse) {
        self.movie = movie
        self.similarMovies = similarMovies
        self.genres = genres
        self.credits = credits
        self.details = details
    }

    var title: String { movie.title }
    var overview: String { movie.overview }

    var posterURL: URL? {
        guard let path = movie.posterPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w500\(path)")
    }

    var genreNames: String {
        guard let ids = movie.genreIDs else { return "-" }
        return genres.filter { ids.contains($0.id) }.map { $0.name }.joined(separator: ", ")
    }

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

    var director: String {
        credits.crew.first(where: { $0.job == "Director" })?.name ?? "-"
    }

    var cast: String {
        credits.cast
            .prefix(5)
            .compactMap { $0.name } 
            .joined(separator: ", ")
    }

    var countries: String {
        details.productionCountries.map { $0.name }.joined(separator: ", ")
    }

    var similar: [Movie] { similarMovies }

    var detailsText: String {
        """
        Título Original: \(title)
        Gênero: \(genreNames)
        Ano de produção: \(releaseDateBR)
        Direção: \(director)
        Elenco: \(cast)
        País: \(countries)
        """
    }
}

