import UIKit
import Kingfisher

class MovieDetailViewController: UIViewController {
//criação de todos os elementos de UI
    private let scrollView = UIScrollView()
    private let contentView = UIView()
    private let posterImageView = UIImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let watchButton = UIButton(type: .system)
    private let favoriteButton = UIButton(type: .system)
    private let segmentedControl = UISegmentedControl(items: ["ASSISTA TAMBÉM", "DETALHES"])
    private let similarMoviesButton = UIButton(type: .system)
    private let detailsButton = UIButton(type: .system)
    private let tabButtonsStackView = UIStackView()
    private let underlineView = UIView()
    private let pageContainerView = UIView()
    private let similarCollectionView: UICollectionView
    private let detailsLabel = UILabel()
    private var viewModel: MovieDetailViewModel?
    private var movie: Movie?
    private var lastKnownWidth: CGFloat = 0
    private var similarCollectionViewHeightConstraint: NSLayoutConstraint?
    private var underlineLeadingConstraint: NSLayoutConstraint!
    var onSimilarMovieTapped: ((Movie) -> Void)?

    init() { //Define o layout da CollectionView
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 12
        layout.minimumInteritemSpacing = 8
        let screenWidth = UIScreen.main.bounds.width
        let itemsPerRow: CGFloat = 3
        let totalSpacing = (itemsPerRow - 1) * layout.minimumInteritemSpacing + 32
        let itemWidth = (screenWidth - totalSpacing) / itemsPerRow
        layout.itemSize = CGSize(width: itemWidth, height: itemWidth * 1.8)
        similarCollectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        similarCollectionView.backgroundColor = .clear
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() { //monta a interface e registra ações dos botões
        super.viewDidLoad()
        view.backgroundColor = .black
        setupUI()
        setupActions()
    }
    
    override func viewWillAppear(_ animated: Bool) { //atualiza o estado do botão de favoritos sempre que a tela aparece
        super.viewWillAppear(animated)
        updateFavoriteButtonState()
    }
    
    override func viewDidLayoutSubviews() { //ajusta a altura da collectionView quando o layout mudar
        super.viewDidLayoutSubviews()
        if view.bounds.width != lastKnownWidth {
            lastKnownWidth = view.bounds.width
            updateCollectionViewHeight()
        }
    }
    
    func configure(with viewModel: MovieDetailViewModel, movie: Movie) { //Configuração com Dados
        self.viewModel = viewModel
        self.movie = movie
        titleLabel.text = viewModel.title
        subtitleLabel.text = viewModel.genreNames
        descriptionLabel.text = viewModel.overview
        detailsLabel.text = viewModel.detailsText
        posterImageView.kf.indicatorType = .activity
        posterImageView.kf.setImage(with: viewModel.posterURL, options: [.transition(.fade(0.2))])
        similarCollectionView.reloadData()
        updateFavoriteButtonState()
        view.layoutIfNeeded()
        updateCollectionViewHeight()
    } //preenche labels, carrega imagem via kingfisher, atualiza lista de filmes similares, e ajusta botao favoritos.

    private func setupActions() { //Ações dos Botões
        segmentedControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        watchButton.addTarget(self, action: #selector(watchButtonTapped), for: .touchUpInside)
        favoriteButton.addTarget(self, action: #selector(favoriteButtonTapped), for: .touchUpInside)
        similarMoviesButton.addTarget(self, action: #selector(tabButtonTapped(_:)), for: .touchUpInside)
        detailsButton.addTarget(self, action: #selector(tabButtonTapped(_:)), for: .touchUpInside)
    }
    
    @objc private func favoriteButtonTapped() { //adiciona ou remove filme da lista de favoritos
        guard let movie = self.movie else { return }
        if FavoritesManager.shared.isFavorite(movie: movie) {
            FavoritesManager.shared.removeFavorite(movie: movie)
        } else {
            FavoritesManager.shared.addFavorite(movie: movie)
        }
        updateFavoriteButtonState()
    }

    @objc private func tabButtonTapped(_ sender: UIButton) { //alterna entre as abas ("ASSISTA TAMBÉM" e "DETALHES")
        let selectedIndex = (sender == similarMoviesButton) ? 0 : 1
        guard selectedIndex != segmentedControl.selectedSegmentIndex else { return }
        segmentedControl.selectedSegmentIndex = selectedIndex
        segmentedControl.sendActions(for: .valueChanged)
    }

    @objc private func segmentChanged() { //anima a underline e troca a exibição entre collectionView e label de detalhes.
        let showSimilar = segmentedControl.selectedSegmentIndex == 0
        if showSimilar {
            self.underlineLeadingConstraint.constant = 0
        } else {
            let offset = self.detailsButton.frame.minX - self.similarMoviesButton.frame.minX
            self.underlineLeadingConstraint.constant = offset
        }
        UIView.animate(withDuration: 0.35, delay: 0, options: .curveEaseInOut, animations: {
            self.contentView.layoutIfNeeded()
            self.similarCollectionView.alpha = showSimilar ? 1 : 0
            self.detailsLabel.alpha = showSimilar ? 0 : 1
        })
        updateButtonStyles()
    }
    
    @objc private func watchButtonTapped() {
        
    }
    
    private func updateFavoriteButtonState() { //Atualização do Botão de Favoritos
        guard let movie = self.movie else { return }
        let isCurrentlyFavorite = FavoritesManager.shared.isFavorite(movie: movie)
        var config = favoriteButton.configuration ?? UIButton.Configuration.filled()
        if isCurrentlyFavorite {
            config.baseBackgroundColor = UIColor(white: 0.1, alpha: 1.0)
            config.baseForegroundColor = .white
            let symbolConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .regular)
            config.image = UIImage(systemName: "checkmark", withConfiguration: symbolConfig)
            var title = AttributedString("Adicionado")
            title.font = .boldSystemFont(ofSize: 16)
            config.attributedTitle = title
        } else {
            config.baseBackgroundColor = .black
            config.baseForegroundColor = .lightGray
            let symbolConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .regular)
            config.image = UIImage(systemName: "star.fill", withConfiguration: symbolConfig)
            var title = AttributedString("Minha Lista")
            title.font = .boldSystemFont(ofSize: 16)
            config.attributedTitle = title
        }
        favoriteButton.configuration = config
    }
    
    private func updateButtonStyles() {
        let isSimilarSelected = segmentedControl.selectedSegmentIndex == 0
        similarMoviesButton.configuration?.baseForegroundColor = isSimilarSelected ? .white : .lightGray
        detailsButton.configuration?.baseForegroundColor = isSimilarSelected ? .lightGray : .white
    }
    
    private func updateCollectionViewHeight() {
        let contentHeight = similarCollectionView.collectionViewLayout.collectionViewContentSize.height
        if similarCollectionViewHeightConstraint?.constant != contentHeight {
            similarCollectionViewHeightConstraint?.constant = contentHeight
        }
    }
    
    private func setupUI() { //Organização da UI
        scrollView.backgroundColor = .clear
        contentView.backgroundColor = .clear
        [scrollView, contentView, posterImageView, titleLabel, subtitleLabel, descriptionLabel, watchButton, favoriteButton, similarCollectionView, detailsLabel, tabButtonsStackView, underlineView, pageContainerView].forEach { //hierarquia de views
            $0.translatesAutoresizingMaskIntoConstraints = false
        }
        titleLabel.font = .boldSystemFont(ofSize: 24); titleLabel.textColor = .white; titleLabel.textAlignment = .center; titleLabel.numberOfLines = 0
        subtitleLabel.font = .systemFont(ofSize: 16); subtitleLabel.textColor = .lightGray; subtitleLabel.textAlignment = .center; subtitleLabel.numberOfLines = 0
        descriptionLabel.font = .systemFont(ofSize: 14); descriptionLabel.textColor = .white; descriptionLabel.numberOfLines = 0
        var watchConfig = UIButton.Configuration.filled(); watchConfig.baseBackgroundColor = .white; watchConfig.baseForegroundColor = .black
        watchConfig.image = UIImage(named: "play_arrow-24px"); watchConfig.imagePlacement = .leading; watchConfig.imagePadding = 8; watchConfig.cornerStyle = .medium
        var watchTitle = AttributedString("Assista"); watchTitle.font = .boldSystemFont(ofSize: 16); watchConfig.attributedTitle = watchTitle
        watchButton.configuration = watchConfig
        var favoriteConfig = UIButton.Configuration.filled()
        favoriteConfig.baseBackgroundColor = .black
        favoriteConfig.background.strokeColor = .white
        favoriteConfig.background.strokeWidth = 1
        favoriteConfig.imagePlacement = .leading
        favoriteConfig.imagePadding = 8
        favoriteConfig.cornerStyle = .medium
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .regular)
        favoriteConfig.image = UIImage(systemName: "star.fill", withConfiguration: symbolConfig)
        var favoriteTitle = AttributedString("Minha Lista")
        favoriteTitle.font = .boldSystemFont(ofSize: 16)
        favoriteConfig.attributedTitle = favoriteTitle
        favoriteButton.configuration = favoriteConfig
        var tabButtonConfig = UIButton.Configuration.plain(); tabButtonConfig.contentInsets = .zero
        var similarTitle = AttributedString("ASSISTA TAMBÉM"); similarTitle.font = .boldSystemFont(ofSize: 14); tabButtonConfig.attributedTitle = similarTitle
        similarMoviesButton.configuration = tabButtonConfig
        var detailsTitle = AttributedString("DETALHES"); detailsTitle.font = .boldSystemFont(ofSize: 14); tabButtonConfig.attributedTitle = detailsTitle
        detailsButton.configuration = tabButtonConfig
        tabButtonsStackView.axis = .horizontal; tabButtonsStackView.distribution = .fillEqually
        tabButtonsStackView.addArrangedSubview(similarMoviesButton); tabButtonsStackView.addArrangedSubview(detailsButton)
        underlineView.backgroundColor = .white; segmentedControl.isHidden = true
        detailsLabel.font = .systemFont(ofSize: 14); detailsLabel.textColor = .white; detailsLabel.numberOfLines = 0
        similarCollectionView.isScrollEnabled = false; similarCollectionView.dataSource = self; similarCollectionView.delegate = self
        similarCollectionView.register(MovieCollectionViewCell.self, forCellWithReuseIdentifier: MovieCollectionViewCell.identifier)
        view.addSubview(scrollView); scrollView.addSubview(contentView)
        contentView.addSubview(posterImageView); contentView.addSubview(titleLabel); contentView.addSubview(subtitleLabel); contentView.addSubview(descriptionLabel)
        contentView.addSubview(watchButton); contentView.addSubview(favoriteButton); contentView.addSubview(tabButtonsStackView); contentView.addSubview(underlineView)
        contentView.addSubview(pageContainerView)
        pageContainerView.addSubview(detailsLabel)
        pageContainerView.addSubview(similarCollectionView)
        similarCollectionViewHeightConstraint = similarCollectionView.heightAnchor.constraint(equalToConstant: 0)
        similarCollectionViewHeightConstraint?.isActive = true
        underlineLeadingConstraint = underlineView.leadingAnchor.constraint(equalTo: similarMoviesButton.leadingAnchor)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor), scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor), scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor), contentView.topAnchor.constraint(equalTo: scrollView.topAnchor), contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            posterImageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20), posterImageView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor), posterImageView.widthAnchor.constraint(equalToConstant: 200), posterImageView.heightAnchor.constraint(equalToConstant: 300),
            titleLabel.topAnchor.constraint(equalTo: posterImageView.bottomAnchor, constant: 12), titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16), titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4), subtitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16), subtitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            descriptionLabel.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 12), descriptionLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16), descriptionLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            watchButton.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 16),
            watchButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            watchButton.heightAnchor.constraint(equalToConstant: 44),
            watchButton.widthAnchor.constraint(equalTo: favoriteButton.widthAnchor),
            favoriteButton.topAnchor.constraint(equalTo: watchButton.topAnchor),
            favoriteButton.leadingAnchor.constraint(equalTo: watchButton.trailingAnchor, constant: 8),
            favoriteButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            favoriteButton.heightAnchor.constraint(equalToConstant: 44),
            tabButtonsStackView.topAnchor.constraint(equalTo: watchButton.bottomAnchor, constant: 24), tabButtonsStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16), tabButtonsStackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            underlineLeadingConstraint,
            underlineView.topAnchor.constraint(equalTo: tabButtonsStackView.bottomAnchor, constant: 4), underlineView.heightAnchor.constraint(equalToConstant: 2), underlineView.widthAnchor.constraint(equalTo: similarMoviesButton.widthAnchor),
            pageContainerView.topAnchor.constraint(equalTo: underlineView.bottomAnchor, constant: 16), pageContainerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor), pageContainerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor), pageContainerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
            similarCollectionView.topAnchor.constraint(equalTo: pageContainerView.topAnchor), similarCollectionView.leadingAnchor.constraint(equalTo: pageContainerView.leadingAnchor, constant: 16), similarCollectionView.trailingAnchor.constraint(equalTo: pageContainerView.trailingAnchor, constant: -16), similarCollectionView.bottomAnchor.constraint(equalTo: pageContainerView.bottomAnchor),
            detailsLabel.topAnchor.constraint(equalTo: pageContainerView.topAnchor), detailsLabel.leadingAnchor.constraint(equalTo: pageContainerView.leadingAnchor, constant: 16), detailsLabel.trailingAnchor.constraint(equalTo: pageContainerView.trailingAnchor, constant: -16), detailsLabel.bottomAnchor.constraint(lessThanOrEqualTo: pageContainerView.bottomAnchor)
        ])
        similarCollectionView.alpha = 1
        detailsLabel.alpha = 0
        updateButtonStyles()
    }
}

extension MovieDetailViewController: UICollectionViewDataSource, UICollectionViewDelegate { //CollectionView (Filmes Similares)
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel?.similar.count ?? 0
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MovieCollectionViewCell.identifier, for: indexPath) as? MovieCollectionViewCell, let movie = viewModel?.similar[indexPath.row] else {
            return UICollectionViewCell()
        }
        cell.configure(with: movie.title, posterPath: movie.posterPath)
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let movie = viewModel?.similar[indexPath.row] else { return }
        onSimilarMovieTapped?(movie)
    }
}
