import UIKit

class FavoritesViewController: UIViewController {

    private var collectionView: UICollectionView!
    private var favoriteMovies: [Movie] = []
    private let viewModel = HomeViewModel()
    private var genres: [Genre] = []
    private var isNavigating = false

    private let columns: CGFloat = 3
    private let itemSpacing: CGFloat = 8
    private let contentInsetH = UIEdgeInsets(top: 8, left: 12, bottom: 12, right: 12)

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
        setupNavTitle()
        setupCollectionView()
        setupEmptyStateLabel()
        Task { self.genres = await viewModel.getGenres() }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let navigationController = navigationController {
            let appearance = UINavigationBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = .black
            appearance.titleTextAttributes = [
                .foregroundColor: UIColor.white,
                .font: UIFont.systemFont(ofSize: 20, weight: .semibold)
            ]
            navigationController.navigationBar.standardAppearance = appearance
            navigationController.navigationBar.scrollEdgeAppearance = appearance
            navigationController.navigationBar.tintColor = .white
            navigationController.navigationBar.prefersLargeTitles = false
            navigationItem.largeTitleDisplayMode = .never
        }
        loadFavorites()
        isNavigating = false
    }

    private func setupNavTitle() {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "Minha Lista"
        label.textColor = .white
        label.font = .systemFont(ofSize: 28, weight: .bold)
        label.isUserInteractionEnabled = false
        container.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            label.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor)
        ])
        let wrapper = UIView(frame: CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 44))
        wrapper.addSubview(container)
        container.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor).isActive = true
        container.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor).isActive = true
        container.topAnchor.constraint(equalTo: wrapper.topAnchor).isActive = true
        container.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor).isActive = true
        navigationItem.titleView = wrapper
    }

    @objc private func loadFavorites() {
        favoriteMovies = FavoritesManager.shared.getFavorites()
        collectionView.reloadData()
        emptyStateLabel.isHidden = !favoriteMovies.isEmpty
    }

    private func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        layout.minimumLineSpacing = itemSpacing
        layout.minimumInteritemSpacing = itemSpacing
        layout.estimatedItemSize = .zero
        layout.sectionInset = .zero

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .background
        collectionView.contentInset = contentInsetH
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(MovieCollectionViewCell.self, forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)

        view.addSubview(collectionView)
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateItemSize()
    }

    private func updateItemSize() {
        guard let flow = collectionView.collectionViewLayout as? UICollectionViewFlowLayout else { return }
        let totalHorizontalInsets = collectionView.contentInset.left + collectionView.contentInset.right
        let totalSpacing = (columns - 1) * itemSpacing
        let availableWidth = collectionView.bounds.width - totalHorizontalInsets - totalSpacing
        var itemWidth = floor(availableWidth / columns)
        if itemWidth * columns + totalSpacing + totalHorizontalInsets > collectionView.bounds.width {
            itemWidth -= 1
        }
        let itemHeight = itemWidth * 1.5
        let newSize = CGSize(width: itemWidth, height: itemHeight)
        if flow.itemSize != newSize {
            flow.itemSize = newSize
            flow.invalidateLayout()
        }
    }

    private func setupEmptyStateLabel() {
        view.addSubview(emptyStateLabel)
        NSLayoutConstraint.activate([
            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    private func navigateToMovieDetails(for movie: Movie) {
        guard !isNavigating else { return }
        isNavigating = true
        Task {
            do {
                let (similar, credits, details) = try await viewModel.fetchMovieDetails(for: movie)
                await MainActor.run {
                    let vm = MovieDetailViewModel(
                        movie: movie,
                        similarMovies: similar,
                        genres: self.genres,
                        credits: credits,
                        details: details
                    )
                    let vc = MovieDetailViewController()
                    vc.configure(with: vm, movie: movie)
                    vc.onSimilarMovieTapped = { [weak self] nextMovie in
                        self?.navigateToMovieDetails(for: nextMovie)
                    }
                    self.navigationController?.pushViewController(vc, animated: true)
                }
            } catch {
                self.isNavigating = false
            }
        }
    }
}

extension FavoritesViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let movie = favoriteMovies[indexPath.item]
        navigateToMovieDetails(for: movie)
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        favoriteMovies.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: MovieCollectionViewCell.identifier,
            for: indexPath
        ) as! MovieCollectionViewCell
        let movie = favoriteMovies[indexPath.item]
        cell.configure(with: movie.title, posterPath: movie.posterPath)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        minimumInteritemSpacingForSectionAt section: Int) -> CGFloat { itemSpacing }

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        minimumLineSpacingForSectionAt section: Int) -> CGFloat { itemSpacing }

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets { .zero }
}

