import UIKit
import Kingfisher


class MovieDetailViewController: UIViewController {

    // MARK: - Views principais
    private let scrollView = UIScrollView() // Scroll principal da tela
    private let contentView = UIView() // Container de todo conteúdo

    private let headerContainerView = UIView() // Container do cabeçalho do filme
    private let backgroundBlurImageView = UIImageView() // Imagem de fundo com blur
    private let gradientView = UIView() // View para gradient sobre a imagem
    private let gradientLayer = CAGradientLayer() // Gradient layer real

    private let posterImageView = UIImageView() // Poster do filme
    private let titleLabel = UILabel() // Título do filme
    private let subtitleLabel = UILabel() // Gêneros ou subtítulo
    private let descriptionLabel = UILabel() // Descrição do filme

    private let watchButton = UIButton(type: .system) // Botão "Assista"
    private let favoriteButton = UIButton(type: .system) // Botão "Minha Lista"

    private let segmentedControl = UISegmentedControl(items: ["ASSISTA TAMBÉM", "DETALHES"]) // Controle de abas
    private let similarMoviesButton = UIButton(type: .system) // Aba "Assista Também"
    private let detailsButton = UIButton(type: .system) // Aba "Detalhes"
    private let tabButtonsStackView = UIStackView() // Stack para as abas
    private let underlineView = UIView() // Linha que indica aba selecionada
    private var underlineLeadingConstraint: NSLayoutConstraint! // Constraint para mover a linha

    private let pageContainerView = UIView() // Container das abas
    private let similarCollectionView: UICollectionView // Lista de filmes similares
    private let detailsLabel = UILabel() // Label de detalhes do filme

    private var viewModel: MovieDetailViewModel? // ViewModel da tela
    private var movie: Movie? // Filme atual
    private var lastKnownWidth: CGFloat = 0 // Última largura da view para recalcular layout
    private var similarCollectionViewHeightConstraint: NSLayoutConstraint? // Altura da collection dinâmica
    var onSimilarMovieTapped: ((Movie) -> Void)? // Callback ao clicar filme similar

    // MARK: - Inicialização
    init() {
        let layout = UICollectionViewFlowLayout() // Layout da collection
        layout.scrollDirection = .vertical // Scroll vertical
        layout.minimumLineSpacing = 12 // Espaço entre linhas
        layout.minimumInteritemSpacing = 8 // Espaço entre colunas

        let screenWidth = UIScreen.main.bounds.width // Largura da tela
        let itemsPerRow: CGFloat = 3 // Quantos itens por linha
        let totalSpacing = (itemsPerRow - 1) * layout.minimumInteritemSpacing + 32 // Espaço total
        let itemWidth = (screenWidth - totalSpacing) / itemsPerRow // Largura de cada item
        layout.itemSize = CGSize(width: itemWidth, height: itemWidth * 1.8) // Tamanho do item

        similarCollectionView = UICollectionView(frame: .zero, collectionViewLayout: layout) // Cria collection
        similarCollectionView.backgroundColor = .background // Cor de fundo

        super.init(nibName: nil, bundle: nil) // Chamada do super
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented") // Não suporta Storyboard
    }

    // MARK: - Ciclo de vida
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .background // Cor de fundo principal
        setupUI() // Monta interface
        setupActions() // Configura ações dos botões

        gradientLayer.colors = [UIColor.black.withAlphaComponent(0.3).cgColor, UIColor.black.cgColor] // Gradient transparente
        gradientLayer.locations = [0.0, 1.0] // Localização do gradient
        gradientView.layer.addSublayer(gradientLayer) // Adiciona ao layer
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateFavoriteButtonState() // Atualiza estado do botão favorito
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if view.bounds.width != lastKnownWidth { // Verifica se mudou a largura
            lastKnownWidth = view.bounds.width
            updateCollectionViewHeight() // Atualiza altura da collection
        }
        gradientLayer.frame = gradientView.bounds // Ajusta frame do gradient
    }

    // MARK: - Configuração com dados do filme
    func configure(with viewModel: MovieDetailViewModel, movie: Movie) {
        self.viewModel = viewModel
        self.movie = movie

        titleLabel.text = viewModel.title // Título
        subtitleLabel.text = viewModel.genreNames // Gêneros
        descriptionLabel.text = viewModel.overview // Sinopse
        detailsLabel.text = viewModel.detailsText // Detalhes completos

        posterImageView.kf.indicatorType = .activity // Spinner enquanto carrega
        posterImageView.kf.setImage(with: viewModel.posterURL, options: [.transition(.fade(0.2))]) // Carrega poster

        let blur = BlurImageProcessor(blurRadius: 3) // Blur
        let downsample = DownsamplingImageProcessor(size: CGSize(width: UIScreen.main.bounds.width, height: 600)) // Reduz tamanho
        let processor = downsample |> blur // Combina processadores
        backgroundBlurImageView.kf.indicatorType = .activity // Spinner
        backgroundBlurImageView.kf.setImage(
            with: viewModel.posterURL,
            options: [
                .processor(processor),
                .scaleFactor(UIScreen.main.scale),
                .transition(.fade(0.25)),
                .cacheOriginalImage
            ]
        )

        similarCollectionView.reloadData() // Recarrega filmes similares
        updateFavoriteButtonState() // Atualiza botão favorito
        view.layoutIfNeeded() // Força layout
        updateCollectionViewHeight() // Ajusta altura collection
    }

    // MARK: - Ações dos botões
    private func setupActions() {
        segmentedControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged) // Mudou aba
        watchButton.addTarget(self, action: #selector(watchButtonTapped), for: .touchUpInside) // Assistir
        favoriteButton.addTarget(self, action: #selector(favoriteButtonTapped), for: .touchUpInside) // Favorito
        similarMoviesButton.addTarget(self, action: #selector(tabButtonTapped(_:)), for: .touchUpInside) // Aba similar
        detailsButton.addTarget(self, action: #selector(tabButtonTapped(_:)), for: .touchUpInside) // Aba detalhes
    }

    // MARK: - Player de Trailer
    @objc private func watchButtonTapped() {
        guard let movie else { return } // Garante que exista filme

        Task {
            do {
                let videos = try await MovieService().fetchMovieVideos(movieId: movie.id) // Busca vídeos
                if let trailer = videos.first(where: { $0.site == "YouTube" && $0.type == "Trailer" }) {
                    await MainActor.run {
                        let playerVC = PlayerViewController(videoKey: trailer.key) // Cria player
                        playerVC.modalTransitionStyle = .crossDissolve //fade in/fade out
                        playerVC.modalPresentationStyle = .fullScreen
                        present(playerVC, animated: true) // Apresenta tela
                    }
                } else {
                    print("Nenhum trailer disponível.")
                }
            } catch {
                print("Erro ao abrir trailer: \(error)")
            }
        }
    }

    @objc private func favoriteButtonTapped() {
        guard let movie else { return } // Verifica filme

        if FavoritesManager.shared.isFavorite(movie: movie) { // Já é favorito?
            FavoritesManager.shared.removeFavorite(movie: movie) // Remove
        } else {
            FavoritesManager.shared.addFavorite(movie: movie) // Adiciona
        }

        updateFavoriteButtonState() // Atualiza UI
    }

    @objc private func tabButtonTapped(_ sender: UIButton) {
        let selectedIndex = (sender == similarMoviesButton) ? 0 : 1 // Define aba
        guard selectedIndex != segmentedControl.selectedSegmentIndex else { return } // Evita repetir
        segmentedControl.selectedSegmentIndex = selectedIndex // Atualiza segment
        segmentedControl.sendActions(for: .valueChanged) // Dispara evento
    }

    @objc private func segmentChanged() {
        let showSimilar = segmentedControl.selectedSegmentIndex == 0 // Qual aba mostrar
        underlineLeadingConstraint.constant = showSimilar ? 0 : detailsButton.frame.minX - similarMoviesButton.frame.minX // Move underline

        UIView.animate(withDuration: 0.35, delay: 0, options: .curveEaseInOut) {
            self.contentView.layoutIfNeeded() // Anima layout
            self.similarCollectionView.alpha = showSimilar ? 1 : 0 // Mostra/oculta collection
            self.detailsLabel.alpha = showSimilar ? 0 : 1 // Mostra/oculta detalhes
        }
        updateButtonStyles() // Atualiza cores das abas
    }

    private func updateFavoriteButtonState() {
        guard let movie else { return }
        let isFav = FavoritesManager.shared.isFavorite(movie: movie) // Verifica favorito
        var config = favoriteButton.configuration ?? UIButton.Configuration.filled() // Pega config atual

        if isFav {
            config.baseBackgroundColor = UIColor(white: 0.1, alpha: 1.0) // Fundo escuro
            config.baseForegroundColor = .white // Texto branco
            config.image = UIImage(systemName: "checkmark") // Ícone check
            var title = AttributedString("Adicionado")
            title.font = .boldSystemFont(ofSize: 16)
            config.attributedTitle = title
        } else {
            config.baseBackgroundColor = .black // Fundo preto
            config.baseForegroundColor = .lightGray // Texto cinza
            config.image = UIImage(systemName: "star.fill") // Ícone estrela
            var title = AttributedString("Minha Lista")
            title.font = .boldSystemFont(ofSize: 16)
            config.attributedTitle = title
        }

        favoriteButton.configuration = config // Aplica config
    }

    private func updateButtonStyles() {
        let isSimilarSelected = segmentedControl.selectedSegmentIndex == 0 // Aba atual
        similarMoviesButton.configuration?.baseForegroundColor = isSimilarSelected ? .white : .lightGray
        detailsButton.configuration?.baseForegroundColor = isSimilarSelected ? .lightGray : .white
    }

    private func updateCollectionViewHeight() {
        let contentHeight = similarCollectionView.collectionViewLayout.collectionViewContentSize.height // Altura do conteúdo
        if similarCollectionViewHeightConstraint?.constant != contentHeight { // Se mudou
            similarCollectionViewHeightConstraint?.constant = contentHeight // Atualiza constraint
        }
    }

    // MARK: - Montagem da interface
    private func setupUI() {
        [scrollView, contentView, headerContainerView, backgroundBlurImageView, gradientView,
         posterImageView, titleLabel, subtitleLabel, descriptionLabel, watchButton, favoriteButton,
         tabButtonsStackView, underlineView, pageContainerView, similarCollectionView, detailsLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false // Desabilita autoresizing
        }

        // Adiciona views na hierarquia
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        contentView.addSubview(headerContainerView)
        headerContainerView.addSubview(backgroundBlurImageView)
        headerContainerView.addSubview(gradientView)
        headerContainerView.addSubview(posterImageView)
        headerContainerView.addSubview(titleLabel)
        headerContainerView.addSubview(subtitleLabel)
        headerContainerView.addSubview(descriptionLabel)
        headerContainerView.addSubview(watchButton)
        headerContainerView.addSubview(favoriteButton)
        headerContainerView.addSubview(tabButtonsStackView)
        headerContainerView.addSubview(underlineView)
        contentView.addSubview(pageContainerView)
        pageContainerView.addSubview(detailsLabel)
        pageContainerView.addSubview(similarCollectionView)

        // Configurações de estilos
        titleLabel.font = .boldSystemFont(ofSize: 24)
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0

        subtitleLabel.font = .systemFont(ofSize: 16)
        subtitleLabel.textColor = .lightGray
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0

        descriptionLabel.font = .systemFont(ofSize: 14)
        descriptionLabel.textColor = .white
        descriptionLabel.numberOfLines = 0

        // Configura botões
        var watchConfig = UIButton.Configuration.filled()
        watchConfig.baseBackgroundColor = .white
        watchConfig.baseForegroundColor = .black
        watchConfig.image = UIImage(named: "play_arrow-24px")
        watchConfig.imagePlacement = .leading
        watchConfig.imagePadding = 8
        var watchTitle = AttributedString("Assista")
        watchTitle.font = .boldSystemFont(ofSize: 16)
        watchConfig.attributedTitle = watchTitle
        watchButton.configuration = watchConfig

        var favoriteConfig = UIButton.Configuration.filled()
        favoriteConfig.baseBackgroundColor = .black
        favoriteConfig.background.strokeColor = .white
        favoriteConfig.background.strokeWidth = 1
        favoriteConfig.image = UIImage(systemName: "star.fill")
        var favoriteTitle = AttributedString("Minha Lista")
        favoriteTitle.font = .boldSystemFont(ofSize: 16)
        favoriteConfig.attributedTitle = favoriteTitle
        favoriteButton.configuration = favoriteConfig

        // Configura abas
        var tabButtonConfig = UIButton.Configuration.plain()
        var similarTitle = AttributedString("ASSISTA TAMBÉM")
        similarTitle.font = .boldSystemFont(ofSize: 14)
        tabButtonConfig.attributedTitle = similarTitle
        similarMoviesButton.configuration = tabButtonConfig
        var detailsTitle = AttributedString("DETALHES")
        detailsTitle.font = .boldSystemFont(ofSize: 14)
        tabButtonConfig.attributedTitle = detailsTitle
        detailsButton.configuration = tabButtonConfig

        tabButtonsStackView.axis = .horizontal
        tabButtonsStackView.distribution = .fillEqually
        tabButtonsStackView.addArrangedSubview(similarMoviesButton)
        tabButtonsStackView.addArrangedSubview(detailsButton)
        underlineView.backgroundColor = .white

        detailsLabel.font = .systemFont(ofSize: 14)
        detailsLabel.textColor = .white
        detailsLabel.numberOfLines = 0

        similarCollectionView.isScrollEnabled = false
        similarCollectionView.dataSource = self
        similarCollectionView.delegate = self
        similarCollectionView.register(MovieCollectionViewCell.self, forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)

        similarCollectionViewHeightConstraint = similarCollectionView.heightAnchor.constraint(equalToConstant: 0) // Constraint dinâmica
        similarCollectionViewHeightConstraint?.isActive = true
        underlineLeadingConstraint = underlineView.leadingAnchor.constraint(equalTo: similarMoviesButton.leadingAnchor) // Constraint underline

        // MARK: - Constraints principais
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),

            headerContainerView.topAnchor.constraint(equalTo: contentView.topAnchor),
            headerContainerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            headerContainerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            headerContainerView.heightAnchor.constraint(greaterThanOrEqualToConstant: 600),

            backgroundBlurImageView.topAnchor.constraint(equalTo: headerContainerView.topAnchor),
            backgroundBlurImageView.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor),
            backgroundBlurImageView.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor),
            backgroundBlurImageView.bottomAnchor.constraint(equalTo: headerContainerView.bottomAnchor),

            gradientView.topAnchor.constraint(equalTo: headerContainerView.topAnchor),
            gradientView.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor),
            gradientView.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor),
            gradientView.bottomAnchor.constraint(equalTo: headerContainerView.bottomAnchor),

            posterImageView.topAnchor.constraint(equalTo: headerContainerView.topAnchor, constant: 20),
            posterImageView.centerXAnchor.constraint(equalTo: headerContainerView.centerXAnchor),
            posterImageView.widthAnchor.constraint(equalToConstant: 200),
            posterImageView.heightAnchor.constraint(equalToConstant: 300),

            titleLabel.topAnchor.constraint(equalTo: posterImageView.bottomAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor, constant: -16),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            subtitleLabel.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor, constant: 16),
            subtitleLabel.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor, constant: -16),

            descriptionLabel.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 12),
            descriptionLabel.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor, constant: 16),
            descriptionLabel.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor, constant: -16),

            watchButton.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 16),
            watchButton.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor, constant: 16),
            watchButton.heightAnchor.constraint(equalToConstant: 44),

            favoriteButton.topAnchor.constraint(equalTo: watchButton.topAnchor),
            favoriteButton.leadingAnchor.constraint(equalTo: watchButton.trailingAnchor, constant: 8),
            favoriteButton.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor, constant: -16),
            favoriteButton.heightAnchor.constraint(equalToConstant: 44),
            watchButton.widthAnchor.constraint(equalTo: favoriteButton.widthAnchor),

            tabButtonsStackView.topAnchor.constraint(equalTo: watchButton.bottomAnchor, constant: 24),
            tabButtonsStackView.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor, constant: 16),
            tabButtonsStackView.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor, constant: -16),

            underlineLeadingConstraint,
            underlineView.topAnchor.constraint(equalTo: tabButtonsStackView.bottomAnchor, constant: 4),
            underlineView.heightAnchor.constraint(equalToConstant: 2),
            underlineView.widthAnchor.constraint(equalTo: similarMoviesButton.widthAnchor),

            pageContainerView.topAnchor.constraint(equalTo: underlineView.bottomAnchor, constant: 16),
            pageContainerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            pageContainerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            pageContainerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),

            similarCollectionView.topAnchor.constraint(equalTo: pageContainerView.topAnchor),
            similarCollectionView.leadingAnchor.constraint(equalTo: pageContainerView.leadingAnchor, constant: 16),
            similarCollectionView.trailingAnchor.constraint(equalTo: pageContainerView.trailingAnchor, constant: -16),
            similarCollectionView.bottomAnchor.constraint(equalTo: pageContainerView.bottomAnchor),

            detailsLabel.topAnchor.constraint(equalTo: pageContainerView.topAnchor),
            detailsLabel.leadingAnchor.constraint(equalTo: pageContainerView.leadingAnchor, constant: 16),
            detailsLabel.trailingAnchor.constraint(equalTo: pageContainerView.trailingAnchor, constant: -16),
            detailsLabel.bottomAnchor.constraint(lessThanOrEqualTo: pageContainerView.bottomAnchor)
        ])

        headerContainerView.bottomAnchor.constraint(equalTo: underlineView.bottomAnchor, constant: 16).isActive = true // Ajuste final
        similarCollectionView.alpha = 1 // Collection visível por padrão
        detailsLabel.alpha = 0 // Detalhes invisíveis por padrão
        updateButtonStyles() // Atualiza cores
    }
}

// MARK: - UICollectionView
extension MovieDetailViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        viewModel?.similar.count ?? 0 // Número de filmes similares
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MovieCollectionViewCell.identifier, for: indexPath) as? MovieCollectionViewCell,
            let movie = viewModel?.similar[indexPath.row]
        else {
            return UICollectionViewCell() // Caso falhe, retorna vazio
        }

        cell.configure(with: movie.title, posterPath: movie.posterPath) // Configura célula
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let movie = viewModel?.similar[indexPath.row] else { return } // Pega filme
        onSimilarMovieTapped?(movie) // Chama callback
    }
}

