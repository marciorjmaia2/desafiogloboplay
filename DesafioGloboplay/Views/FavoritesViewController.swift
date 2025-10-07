import UIKit

class FavoritesViewController: UIViewController {

    private var collectionView: UICollectionView!
    private var favoriteMovies: [Movie] = []
    private let viewModel = HomeViewModel()
    private var genres: [Genre] = []
    private var isNavigating = false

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
        view.backgroundColor = .background
        title = "Minha Lista"

        setupCollectionView()
        setupEmptyStateLabel()

        Task {
            self.genres = await viewModel.getGenres()
            updateFavorites()
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(favoritesUpdated),
            name: FavoritesManager.favoritesChangedNotification,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateFavorites()
    }

    private func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 12
        layout.minimumInteritemSpacing = 12

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .background
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(MovieCollectionViewCell.self,
                                forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)

        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func setupEmptyStateLabel() {
        view.addSubview(emptyStateLabel)
        NSLayoutConstraint.activate([
            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    @objc private func favoritesUpdated() {
        updateFavorites()
    }

    private func updateFavorites() {
        favoriteMovies = FavoritesManager.shared.getFavorites()
        collectionView.reloadData()
        emptyStateLabel.isHidden = !favoriteMovies.isEmpty
    }

    private func navigateToMovieDetails(for movie: Movie) {
        guard !isNavigating else { return }
        isNavigating = true

        Task { [weak self] in
            guard let self else { return }
            do {
                let (similar, credits, details) = try await viewModel.fetchMovieDetails(for: movie)
                let vm = MovieDetailViewModel(
                    movie: movie,
                    similarMovies: similar,
                    genres: self.genres,
                    credits: credits,
                    details: details
                )
                let vc = MovieDetailViewController()
                vc.configure(with: vm, movie: movie)
                vc.onSimilarMovieTapped = { [weak self] next in self?.navigateToMovieDetails(for: next) }
                self.navigationController?.pushViewController(vc, animated: true)
                self.isNavigating = false
            } catch {
                print("❌ Erro ao navegar: \(error)")
                self.isNavigating = false
            }
        }
    }
}

extension FavoritesViewController: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        favoriteMovies.count
    }

    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: MovieCollectionViewCell.identifier,
            for: indexPath
        ) as! MovieCollectionViewCell

        let movie = favoriteMovies[indexPath.item]
        cell.configure(with: movie.title, posterPath: movie.posterPath)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView,
                        didSelectItemAt indexPath: IndexPath) {
        let movie = favoriteMovies[indexPath.item]
        navigateToMovieDetails(for: movie)
    }

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        let width = (collectionView.bounds.width - 32) / 3
        return CGSize(width: width, height: width * 1.5)
    }
}

