import UIKit

class HomeViewController: UIViewController {
    private let viewModel = HomeViewModel()
    private var isNavigating = false
    private var searchResults: [Movie] = []
    private let searchController = UISearchController(searchResultsController: nil)

    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewCompositionalLayout { _, _ in
            HomeViewController.createSectionLayout()
        }
        let cv = UICollectionView(frame: .zero, collectionViewLayout: layout)
        cv.translatesAutoresizingMaskIntoConstraints = false
        cv.backgroundColor = .background
        cv.dataSource = self
        cv.delegate = self
        cv.register(MovieCollectionViewCell.self, forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)
        cv.register(SectionHeaderView.self,
                    forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                    withReuseIdentifier: SectionHeaderView.identifier)
        cv.contentInset.top = 20
        return cv
    }()

    private lazy var searchCollectionView: UICollectionView = {
        let flow = UICollectionViewFlowLayout()
        flow.minimumLineSpacing = 8
        flow.minimumInteritemSpacing = 8
        flow.estimatedItemSize = .zero
        let cv = UICollectionView(frame: .zero, collectionViewLayout: flow)
        cv.translatesAutoresizingMaskIntoConstraints = false
        cv.backgroundColor = .background
        cv.dataSource = self
        cv.delegate = self
        cv.register(MovieCollectionViewCell.self, forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)
        cv.isHidden = true
        return cv
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .background
        setupNavigationBar()
        setupSearch()
        setupLayout()
        Task {
            await viewModel.fetchGenresAndMovies()
            collectionView.reloadData()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let flow = searchCollectionView.collectionViewLayout as? UICollectionViewFlowLayout {
            flow.invalidateLayout()
        }
    }

    private func setupNavigationBar() {
        let logoImage = UIImage(named: "globoplayLogo")?.withRenderingMode(.alwaysTemplate)
        let logoImageView = UIImageView(image: logoImage)
        logoImageView.contentMode = .scaleAspectFit
        logoImageView.tintColor = .white
        logoImageView.translatesAutoresizingMaskIntoConstraints = false

        let containerView = UIView()
        containerView.addSubview(logoImageView)

        NSLayoutConstraint.activate([
            logoImageView.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            logoImageView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor, constant: -20),
            logoImageView.widthAnchor.constraint(equalToConstant: 160),
            logoImageView.heightAnchor.constraint(equalToConstant: 55)
        ])

        navigationItem.titleView = containerView
        navigationController?.navigationBar.setBackgroundImage(UIImage(), for: .default)
        navigationController?.navigationBar.shadowImage = UIImage()
        navigationController?.navigationBar.backgroundColor = .black
        navigationController?.navigationBar.tintColor = .white
    }

    private func setupSearch() {
        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.hidesNavigationBarDuringPresentation = false
        searchController.searchBar.placeholder = "Buscar filmes"
        searchController.searchBar.autocapitalizationType = .none
        searchController.searchBar.returnKeyType = .search
        searchController.searchBar.delegate = self
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true
    }

    private func setupLayout() {
        view.addSubview(collectionView)
        view.addSubview(searchCollectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            searchCollectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            searchCollectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            searchCollectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            searchCollectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func setSearchVisible(_ visible: Bool) {
        searchCollectionView.isHidden = !visible
        collectionView.isHidden = visible
    }

    private func performSearch(_ query: String) {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else {
            searchResults = []
            searchCollectionView.reloadData()
            setSearchVisible(false)
            return
        }
        setSearchVisible(true)
        Task {
            do {
                let results = try await viewModel.searchMovies(query: q)
                await MainActor.run {
                    self.searchResults = results
                    self.searchCollectionView.reloadData()
                }
            } catch {
                await MainActor.run {
                    self.searchResults = []
                    self.searchCollectionView.reloadData()
                }
            }
        }
    }

    private func navigateToMovieDetails(for movie: Movie) {
        guard !isNavigating else { return }
        isNavigating = true

        Task { [weak self] in
            guard let self else { return }
            do {
                // busca informações completas do filme
                let (similar, credits, details) = try await viewModel.fetchMovieDetails(for: movie)

                // cria o ViewModel de detalhes
                let vm = MovieDetailViewModel(
                    movie: movie,
                    similarMovies: similar,
                    genres: self.viewModel.genres,
                    credits: credits,
                    details: details
                )

                // instancia a tela de detalhes
                let vc = MovieDetailViewController()
                vc.configure(with: vm, movie: movie)
                vc.onSimilarMovieTapped = { [weak self] next in
                    self?.navigateToMovieDetails(for: next)
                }

                await MainActor.run {
                    self.navigationController?.pushViewController(vc, animated: true)
                    self.isNavigating = false
                }

            } catch {
                print("❌ Erro ao abrir detalhes: \(error)")
                self.isNavigating = false
            }
        }
    }

    static func createSectionLayout() -> NSCollectionLayoutSection {
        let item = NSCollectionLayoutItem(
            layoutSize: .init(widthDimension: .absolute(140), heightDimension: .absolute(220))
        )
        item.contentInsets = .init(top: 0, leading: 0, bottom: 0, trailing: 8)

        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: .init(widthDimension: .absolute(140), heightDimension: .absolute(220)),
            subitems: [item]
        )

        let section = NSCollectionLayoutSection(group: group)
        section.orthogonalScrollingBehavior = .continuous
        section.contentInsets = .init(top: 0, leading: 16, bottom: 20, trailing: 16)

        let header = NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: .init(widthDimension: .fractionalWidth(1.0), heightDimension: .absolute(40)),
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )
        section.boundarySupplementaryItems = [header]
        return section
    }
}

extension HomeViewController: UISearchResultsUpdating, UISearchBarDelegate {
    func updateSearchResults(for searchController: UISearchController) {
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(triggerSearch), object: nil)
        perform(#selector(triggerSearch), with: nil, afterDelay: 0.35)
    }

    @objc private func triggerSearch() {
        performSearch(searchController.searchBar.text ?? "")
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        performSearch("")
    }
}

extension HomeViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        collectionView === self.collectionView ? viewModel.numberOfSections() : 1
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        collectionView === self.collectionView ? viewModel.numberOfItems(in: section) : searchResults.count
    }

    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: MovieCollectionViewCell.identifier,
            for: indexPath
        ) as! MovieCollectionViewCell

        if collectionView === self.collectionView {
            if let movie = viewModel.movieAt(indexPath: indexPath) {
                cell.configure(with: movie.title, posterPath: movie.posterPath)
            }
        } else {
            let movie = searchResults[indexPath.item]
            cell.configure(with: movie.title, posterPath: movie.posterPath)
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView === self.collectionView, let movie = viewModel.movieAt(indexPath: indexPath) {
            navigateToMovieDetails(for: movie)
        } else {
            let movie = searchResults[indexPath.item]
            navigateToMovieDetails(for: movie)
        }
    }

    func collectionView(_ collectionView: UICollectionView,
                        viewForSupplementaryElementOfKind kind: String,
                        at indexPath: IndexPath) -> UICollectionReusableView {
        guard kind == UICollectionView.elementKindSectionHeader else {
            return UICollectionReusableView()
        }

        let header = collectionView.dequeueReusableSupplementaryView(
            ofKind: kind,
            withReuseIdentifier: SectionHeaderView.identifier,
            for: indexPath
        ) as! SectionHeaderView

        if collectionView === self.collectionView {
            header.configure(title: viewModel.genreName(for: indexPath.section))
        } else {
            header.configure(title: "")
        }

        return header
    }

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        if collectionView === self.searchCollectionView {
            let columns: CGFloat = 3
            let spacing: CGFloat = 8
            let sectionInset = UIEdgeInsets(top: 8, left: 12, bottom: 12, right: 12)
            let totalSpacing = (columns - 1) * spacing + sectionInset.left + sectionInset.right
            let rawWidth = (collectionView.bounds.width - totalSpacing) / columns
            let width = floor(rawWidth)
            return CGSize(width: width, height: width * 1.5)
        } else {
            return CGSize(width: 140, height: 220)
        }
    }
}

