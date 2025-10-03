import UIKit

class HomeViewController: UIViewController {
    private let viewModel = HomeViewModel()
    private var isNavigating = false // evita que o usuário abra várias telas seguidas

    // CollectionView principal que usa layout composicional (carrossel horizontal por seção)
    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewCompositionalLayout { _, _ in
            return HomeViewController.createSectionLayout()
        }
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = UIColor(named: "BackgroundColor")
        collectionView.dataSource = self
        collectionView.delegate = self
        // Célula dos filmes
        collectionView.register(MovieCollectionViewCell.self,
                                forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)
        // Cabeçalho das seções
        collectionView.register(SectionHeaderView.self,
                                forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                                withReuseIdentifier: SectionHeaderView.identifier)
        collectionView.contentInset.top = 20
        return collectionView
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupNavigationBar() // configura barra de navegação com logo
        setupLayout()        // adiciona collectionView na tela

        // Busca gêneros e filmes e atualiza a CollectionView
        Task {
            await viewModel.fetchGenresAndMovies()
            collectionView.reloadData()
        }
    }

    // Customiza NavigationBar com o logo do Globoplay centralizado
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
            logoImageView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor, constant: -6),
            logoImageView.widthAnchor.constraint(equalToConstant: 120),
            logoImageView.heightAnchor.constraint(equalToConstant: 40)
        ])

        navigationItem.titleView = containerView
        navigationController?.navigationBar.setBackgroundImage(UIImage(), for: .default)
        navigationController?.navigationBar.shadowImage = UIImage()
        navigationController?.navigationBar.backgroundColor = .black
        navigationController?.navigationBar.tintColor = .white
    }

    // Layout da tela com AutoLayout para ocupar toda a área
    private func setupLayout() {
        view.addSubview(collectionView)
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    // Navega para a tela de detalhes de um filme
    private func navigateToMovieDetails(for movie: Movie) {
        guard !isNavigating else { return }
        isNavigating = true

        Task { [weak self] in
            guard let self = self else {
                self?.isNavigating = false
                return
            }
            
            do {
                // Busca detalhes, filmes similares e créditos
                let (similar, credits, details) = try await self.viewModel.fetchMovieDetails(for: movie)

                // Cria o ViewModel da tela de detalhes
                let detailViewModel = MovieDetailViewModel(
                    movie: movie,
                    similarMovies: similar,
                    genres: self.viewModel.genres,
                    credits: credits,
                    details: details
                )

                // Instancia a tela de detalhes
                let detailVC = MovieDetailViewController()
                detailVC.configure(with: detailViewModel, movie: movie)
                
                // Permite que dentro da tela de detalhes seja possível navegar para outro filme similar
                detailVC.onSimilarMovieTapped = { [weak self] nextMovie in
                    self?.navigateToMovieDetails(for: nextMovie)
                }
                
                // Faz o push para a tela de detalhes
                self.navigationController?.pushViewController(detailVC, animated: true)
                self.isNavigating = false
                
            } catch {
                print("Erro ao carregar detalhes:", error)
                self.isNavigating = false
            }
        }
    }

    // Define o layout das seções da CollectionView (carrossel de filmes)
    static func createSectionLayout() -> NSCollectionLayoutSection {
        // Item de filme
        let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(
            widthDimension: .absolute(140),
            heightDimension: .absolute(220)
        ))
        item.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 8)

        // Grupo contendo os itens
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: NSCollectionLayoutSize(
                widthDimension: .absolute(140),
                heightDimension: .absolute(220)
            ),
            subitems: [item]
        )

        // Seção com scroll horizontal contínuo
        let section = NSCollectionLayoutSection(group: group)
        section.orthogonalScrollingBehavior = .continuous
        section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 20, trailing: 16)

        // Cabeçalho (título da seção, ex: "Populares", "Comédia")
        let header = NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0), heightDimension: .absolute(40)),
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )
        section.boundarySupplementaryItems = [header]

        return section
    }
}

// DataSource da CollectionView
extension HomeViewController: UICollectionViewDataSource {
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return viewModel.numberOfSections()
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.numberOfItems(in: section)
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: MovieCollectionViewCell.identifier,
            for: indexPath
        ) as? MovieCollectionViewCell else { return UICollectionViewCell() }

        if let movie = viewModel.movieAt(indexPath: indexPath) {
            cell.configure(with: movie.title, posterPath: movie.posterPath)
        }
        return cell
    }

    // Cabeçalho da seção (com o título)
    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        guard kind == UICollectionView.elementKindSectionHeader,
              let header = collectionView.dequeueReusableSupplementaryView(
                ofKind: kind,
                withReuseIdentifier: SectionHeaderView.identifier,
                for: indexPath
              ) as? SectionHeaderView else {
            return UICollectionReusableView()
        }
        header.configure(title: viewModel.titleForSection(indexPath.section))
        return header
    }
}

// Delegate da CollectionView
extension HomeViewController: UICollectionViewDelegate {
    // Quando o usuário toca em um filme, abre os detalhes
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let movie = viewModel.movieAt(indexPath: indexPath) else { return }
        navigateToMovieDetails(for: movie)
    }
}

