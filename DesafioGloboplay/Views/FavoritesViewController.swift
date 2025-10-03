import UIKit

class FavoritesViewController: UIViewController {

    private var collectionView: UICollectionView!
    private var favoriteMovies: [Movie] = [] // Array de filmes favoritos
    private let viewModel = HomeViewModel()  // Reuso do ViewModel para buscar detalhes
    private var genres: [Genre] = []
    private var isNavigating = false // Evita navegações múltiplas rápidas
    
    // Label exibida quando a lista está vazia
    private let emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "Sua lista está vazia."
        label.textColor = .lightGray
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "Minha Lista"
        
        setupCollectionView()    // Cria a CollectionView
        setupEmptyStateLabel()   // Configura o texto da tela vazia
        
        // Busca os gêneros de filmes de forma assíncrona
        Task {
            self.genres = await viewModel.getGenres()
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // Configuração da aparência da NavigationBar
        if let navigationController = navigationController {
            let appearance = UINavigationBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = .black
            
            // Fonte e cor do título "normal"
            appearance.titleTextAttributes = [
                .foregroundColor: UIColor.white,
                .font: UIFont.systemFont(ofSize: 15, weight: .semibold)
            ]
            
            // Fonte e cor do título grande
            appearance.largeTitleTextAttributes = [
                .foregroundColor: UIColor.white,
                .font: UIFont.systemFont(ofSize: 28, weight: .bold)
            ]
            
            navigationController.navigationBar.standardAppearance = appearance
            navigationController.navigationBar.scrollEdgeAppearance = appearance
            navigationController.navigationBar.tintColor = .white
            navigationController.navigationBar.prefersLargeTitles = true
            navigationItem.largeTitleDisplayMode = .always
        }
        
        // Carrega favoritos sempre que a tela aparecer
        loadFavorites()
        isNavigating = false
    }

    // Carrega filmes favoritos do FavoritesManager
    @objc private func loadFavorites() {
        self.favoriteMovies = FavoritesManager.shared.getFavorites()
        self.collectionView.reloadData()
        // Exibe mensagem de lista vazia se não houver filmes
        emptyStateLabel.isHidden = !favoriteMovies.isEmpty
    }
    
    // Configura a CollectionView que lista os filmes
    private func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        layout.minimumLineSpacing = 10
        layout.minimumInteritemSpacing = 10
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .background
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(MovieCollectionViewCell.self, forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)
        view.addSubview(collectionView)
        
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    // Configura o label exibido quando a lista está vazia
    private func setupEmptyStateLabel() {
        view.addSubview(emptyStateLabel)
        NSLayoutConstraint.activate([
            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    // Navega para os detalhes de um filme
    private func navigateToMovieDetails(for movie: Movie) {
        guard !isNavigating else { return } // Evita múltiplos cliques rápidos
        isNavigating = true
        Task {
            do {
                // Busca detalhes do filme
                let (similar, credits, details) = try await viewModel.fetchMovieDetails(for: movie)
                await MainActor.run {
                    // Cria ViewModel de detalhes
                    let detailViewModel = MovieDetailViewModel(
                        movie: movie,
                        similarMovies: similar,
                        genres: self.genres,
                        credits: credits,
                        details: details
                    )
                    // Cria e configura a tela de detalhes
                    let detailVC = MovieDetailViewController()
                    detailVC.configure(with: detailViewModel, movie: movie)
                    // Permite navegar para outro filme similar dentro da tela de detalhes
                    detailVC.onSimilarMovieTapped = { [weak self] nextMovie in
                        self?.navigateToMovieDetails(for: nextMovie)
                    }
                    // Faz o push na NavigationController
                    self.navigationController?.pushViewController(detailVC, animated: true)
                }
            } catch {
                self.isNavigating = false
            }
        }
    }
}

extension FavoritesViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    
    // Ação ao selecionar um item → abre detalhes do filme
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let movie = favoriteMovies[indexPath.item]
        navigateToMovieDetails(for: movie)
    }

    // Quantidade de itens na lista
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return favoriteMovies.count
    }

    // Criação da célula para cada filme
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: MovieCollectionViewCell.identifier,
            for: indexPath
        ) as! MovieCollectionViewCell
        let movie = favoriteMovies[indexPath.item]
        cell.configure(with: movie.title, posterPath: movie.posterPath)
        return cell
    }
    
    // Define o tamanho de cada célula (3 por linha)
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        let itemsPerRow: CGFloat = 3
        let totalSpacing = (itemsPerRow - 1) * 10 + 32
        let width = (collectionView.bounds.width - totalSpacing) / itemsPerRow
        return CGSize(width: width, height: width * 1.8)
    }
    
    // Define margens internas da grid
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        return UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)
    }
}

