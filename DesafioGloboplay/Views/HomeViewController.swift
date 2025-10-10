import UIKit

class HomeViewController: UIViewController {

    // MARK: - Variáveis de controle e dados
    private let viewModel = HomeViewModel()
    private var isNavigating = false //abrir uma tela por vez
    private var searchResults: [Movie] = [] //criação de lista de filmes encontrados na busca
    private let searchController = UISearchController(searchResultsController: nil) //classe UIKit que adiciona uma barra de pesquisa (dentro de uma tela)

    // MARK: - Componentes visuais
    private lazy var collectionView: UICollectionView = { //lista principal da tela inicial
        let layout = UICollectionViewCompositionalLayout { _, _ in
            HomeViewController.createSectionLayout() //metodo createSectionLayout() define o tamanho e espaçamento dos filmes.
        }

        let cv = UICollectionView(frame: .zero, collectionViewLayout: layout) //Cria a lista cv começando vazia e usando o layout
        cv.translatesAutoresizingMaskIntoConstraints = false
        cv.backgroundColor = .background
        cv.dataSource = self
        cv.delegate = self
        cv.register(MovieCollectionViewCell.self,
                    forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)
        cv.register(SectionHeaderView.self,
                    forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                    withReuseIdentifier: SectionHeaderView.identifier)
        cv.contentInset.top = 20
        return cv
    }()

    private lazy var searchCollectionView: UICollectionView = { //Cria a lista de resultados da busca
        let flow = UICollectionViewFlowLayout()
        flow.minimumLineSpacing = 8
        flow.minimumInteritemSpacing = 8
        flow.estimatedItemSize = .zero //cada célula terá um tamanho fixo definido manualmente

        let cv = UICollectionView(frame: .zero, collectionViewLayout: flow) // Cria a lista (cv) usando o layout (flow)
        cv.translatesAutoresizingMaskIntoConstraints = false
        cv.backgroundColor = .background
        cv.dataSource = self
        cv.delegate = self
        cv.register(MovieCollectionViewCell.self,
                    forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)
        cv.isHidden = true // Esconde até o usuário começar a buscar
        return cv
    }()

    // MARK: - Ciclo de vida da View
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

    override func viewDidLayoutSubviews() { //Essa função é chamada toda vez que o sistema redesenha a tela
        super.viewDidLayoutSubviews()
        // Garante que o layout da CollectionView de busca seja atualizado corretamente
        if let flow = searchCollectionView.collectionViewLayout as? UICollectionViewFlowLayout {
            flow.invalidateLayout()
        }
    }

    // MARK: - Configuração da Navigation Bar
    private func setupNavigationBar() {
        let logoImage = UIImage(named: "globoplayLogo")?.withRenderingMode(.alwaysTemplate)
        let logoImageView = UIImageView(image: logoImage)
        logoImageView.contentMode = .scaleAspectFit
        logoImageView.tintColor = .white
        logoImageView.translatesAutoresizingMaskIntoConstraints = false

        let containerView = UIView() //Cria uma view “caixa” (container) pra segurar o logo
        containerView.addSubview(logoImageView)

        NSLayoutConstraint.activate([
            logoImageView.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            logoImageView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor, constant: -20),
            logoImageView.widthAnchor.constraint(equalToConstant: 160),
            logoImageView.heightAnchor.constraint(equalToConstant: 55)
        ])

        navigationItem.titleView = containerView
        //removem o fundo e a sombra padrão da barra.
        navigationController?.navigationBar.setBackgroundImage(UIImage(), for: .default)
        navigationController?.navigationBar.shadowImage = UIImage()
        navigationController?.navigationBar.backgroundColor = .black
        navigationController?.navigationBar.tintColor = .white
    }

    // MARK: - Configuração da barra de busca (Search Bar)
    private func setupSearch() {
        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false// impede o efeito de escurecer o fundo quando a barra de busca é ativada
        searchController.hidesNavigationBarDuringPresentation = false //impede que a barra superior (com o logo Globoplay) desapareça
        searchController.searchBar.placeholder = "Buscar filmes"
        searchController.searchBar.autocapitalizationType = .none //mpede o teclado de colocar letra maiúscula automaticamente no começo da busca
        searchController.searchBar.returnKeyType = .search //Muda o botão “Enter” do teclado para “Buscar”.
        searchController.searchBar.delegate = self

        navigationItem.searchController = searchController //Coloca a barra de busca na parte de cima da tela.
        navigationItem.hidesSearchBarWhenScrolling = false //manter a barra visível o tempo todo
        definesPresentationContext = true //Limita a busca a essa tela.
    }

    // MARK: - Configuração do layout das CollectionViews
    private func setupLayout() {
        view.addSubview(collectionView)
        view.addSubview(searchCollectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),//fica encostada no topo da tela — mas respeitando o espaço seguro
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            searchCollectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),//fica encostada no topo da tela — mas respeitando o espaço seguro
            searchCollectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            searchCollectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            searchCollectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    // MARK: - Alterna entre a tela normal e a tela de resultados
    private func setSearchVisible(_ visible: Bool) {
        searchCollectionView.isHidden = !visible
        collectionView.isHidden = visible
    }

    // MARK: - Lógica principal da busca
    private func performSearch(_ query: String) {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines) //recebe um texto chamado query, que é o que o usuário digitou na barra de busca.
        //Limpa o texto da busca (tira espaços)

        guard !q.isEmpty else {  // Se a busca estiver vazia → limpa a tela e mostra novamente os gêneros
            searchResults = []
            searchCollectionView.reloadData()
            setSearchVisible(false)
            return
        }

        // Mostra os resultados
        setSearchVisible(true)

        Task {
            do { //roda a busca
                let results = try await viewModel.searchMovies(query: q) //O app pede ao viewModel para procurar os filmes com o nome digitado (q).
                await MainActor.run { //Quando a resposta chega, o app volta pra tela principal (MainActor)
                    self.searchResults = results //guarda os filmes que vieram da API.
                    self.searchCollectionView.reloadData() //recarrega a tela com os novos filmes.
                }
            } catch {
                await MainActor.run {
                    self.searchResults = []
                    self.searchCollectionView.reloadData()
                }
            }
        }
    }

    // MARK: - Navegação para tela de detalhes
    private func navigateToMovieDetails(for movie: Movie) {
        guard !isNavigating else { return } //impede que a tela seja aberta duas vezes seguidas.
        isNavigating = true

        Task { [weak self] in
            guard let self else { return }
            do {
                // Busca informações completas do filme
                let (similar, credits, details) = try await viewModel.fetchMovieDetails(for: movie) //requisição completa dos detalhes do filme na API

                let vm = MovieDetailViewModel( // Cria o ViewModel de detalhes
                    movie: movie,
                    similarMovies: similar,
                    genres: self.viewModel.genres,
                    credits: credits,
                    details: details
                )

                // Instancia e configura a tela de detalhes
                let vc = MovieDetailViewController()
                vc.configure(with: vm, movie: movie)

                // Permite navegar entre filmes semelhantes dentro da tela de detalhes
                vc.onSimilarMovieTapped = { [weak self] next in
                    self?.navigateToMovieDetails(for: next)
                }

                await MainActor.run {
                    self.navigationController?.pushViewController(vc, animated: true)
                    self.isNavigating = false
                }

            } catch {
                print("Erro ao abrir detalhes: \(error)")
                self.isNavigating = false
            }
        }
    }

    // MARK: - Layout da seção principal (Compositional Layout)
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
            layoutSize: .init(widthDimension: .fractionalWidth(1.0),
                              heightDimension: .absolute(40)),
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )

        section.boundarySupplementaryItems = [header]
        return section
    }
}

// MARK: - Atualização dos resultados da busca
extension HomeViewController: UISearchResultsUpdating, UISearchBarDelegate {

    func updateSearchResults(for searchController: UISearchController) {
        NSObject.cancelPreviousPerformRequests(withTarget: self,
                                               selector: #selector(triggerSearch),
                                               object: nil)
        perform(#selector(triggerSearch), with: nil, afterDelay: 0.35)
    }

    @objc private func triggerSearch() {
        performSearch(searchController.searchBar.text ?? "")
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        performSearch("")
    }
}

// MARK: - Configuração da CollectionView
extension HomeViewController: UICollectionViewDataSource,
                              UICollectionViewDelegate,
                              UICollectionViewDelegateFlowLayout {

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        collectionView === self.collectionView ? viewModel.numberOfSections() : 1
    }

    func collectionView(_ collectionView: UICollectionView,
                        numberOfItemsInSection section: Int) -> Int {
        collectionView === self.collectionView ?
        viewModel.numberOfItems(in: section) :
        searchResults.count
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

    func collectionView(_ collectionView: UICollectionView,
                        didSelectItemAt indexPath: IndexPath) {
        if collectionView === self.collectionView,
           let movie = viewModel.movieAt(indexPath: indexPath) {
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

