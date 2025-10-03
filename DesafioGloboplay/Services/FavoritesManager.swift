import Foundation

class FavoritesManager {
    
    // Instância única (Singleton) que será usada em todo o app
    static let shared = FavoritesManager()
    
    // Notificação enviada sempre que a lista de favoritos mudar
    static let favoritesChangedNotification = Notification.Name("favoritesChanged")
    
    // Chave usada no UserDefaults para armazenar os filmes favoritos
    private let favoritesKey = "favoriteMovies"
    
    // Lista de filmes favoritos armazenada em memória
    private var favoriteMovies: [Movie] = []

    // Construtor privado → impede que a classe seja instanciada fora (garante Singleton)
    private init() {
        loadFavorites()
    }

    // Carrega os favoritos salvos no UserDefaults
    private func loadFavorites() {
        guard let data = UserDefaults.standard.data(forKey: favoritesKey) else { return }
        do {
            // Decodifica os dados (JSON) de volta para [Movie]
            self.favoriteMovies = try JSONDecoder().decode([Movie].self, from: data)
        } catch {
            print("Erro ao decodificar filmes favoritos: \(error)")
        }
    }

    // Salva a lista de favoritos no UserDefaults
    private func saveFavorites() {
        do {
            // Converte o array [Movie] para JSON
            let data = try JSONEncoder().encode(favoriteMovies)
            // Armazena no UserDefaults
            UserDefaults.standard.set(data, forKey: favoritesKey)
            // Notifica outras partes do app que os favoritos foram alterados
            NotificationCenter.default.post(name: Self.favoritesChangedNotification, object: nil)
        } catch {
            print("Erro ao codificar filmes favoritos: \(error)")
        }
    }

    // Adiciona um novo filme à lista de favoritos
    func addFavorite(movie: Movie) {
        // Só adiciona se ainda não estiver na lista
        guard !isFavorite(movie: movie) else { return }
        favoriteMovies.append(movie)
        saveFavorites()
    }

    // Remove um filme da lista de favoritos pelo ID
    func removeFavorite(movie: Movie) {
        favoriteMovies.removeAll { $0.id == movie.id }
        saveFavorites()
    }

    // Verifica se um filme já está nos favoritos
    func isFavorite(movie: Movie) -> Bool {
        return favoriteMovies.contains(movie)
    }
    
    // Retorna todos os filmes favoritos
    func getFavorites() -> [Movie] {
        return favoriteMovies
    }
}

