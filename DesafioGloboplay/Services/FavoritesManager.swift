import Foundation

class FavoritesManager {
    static let shared = FavoritesManager()
    static let favoritesChangedNotification = Notification.Name("favoritesChanged")
    private let favoritesKey = "favoriteMovies"
    private var favoriteMovies: [Movie] = []

    private init() {
        loadFavorites()
    }

    private func loadFavorites() {
        guard let data = UserDefaults.standard.data(forKey: favoritesKey) else { return }
        do {
            self.favoriteMovies = try JSONDecoder().decode([Movie].self, from: data)
        } catch {
            print("Erro ao decodificar filmes favoritos: \(error)")
        }
    }

    private func saveFavorites() {
        do {
            let data = try JSONEncoder().encode(favoriteMovies)
            UserDefaults.standard.set(data, forKey: favoritesKey)
            NotificationCenter.default.post(name: Self.favoritesChangedNotification, object: nil)
        } catch {
            print("Erro ao codificar filmes favoritos: \(error)")
        }
    }

    func addFavorite(movie: Movie) {
        guard !isFavorite(movie: movie) else { return }
        favoriteMovies.append(movie)
        saveFavorites()
    }

    func removeFavorite(movie: Movie) {
        favoriteMovies.removeAll { $0.id == movie.id }
        saveFavorites()
    }

    func isFavorite(movie: Movie) -> Bool {
        return favoriteMovies.contains { $0.id == movie.id }
    }

    func getFavorites() -> [Movie] {
        return favoriteMovies
    }
}

