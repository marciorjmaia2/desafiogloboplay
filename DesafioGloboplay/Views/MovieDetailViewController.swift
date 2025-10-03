import UIKit
import Kingfisher

class MovieDetailViewController: UIViewController {

    private let scrollView = UIScrollView()
    private let contentView = UIView()

    private let headerContainerView = UIView()
    private let backgroundBlurImageView = UIImageView()
    private let gradientView = UIView()
    private let gradientLayer = CAGradientLayer()
    private let dimView: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor.black.withAlphaComponent(0.18)
        return v
    }()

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
    private var underlineLeadingConstraint: NSLayoutConstraint!

    private let pageContainerView = UIView()
    private let similarCollectionView: UICollectionView
    private let detailsLabel = UILabel()

    private var viewModel: MovieDetailViewModel?
    private var movie: Movie?
    private var lastKnownWidth: CGFloat = 0
    private var similarCollectionViewHeightConstraint: NSLayoutConstraint?
    var onSimilarMovieTapped: ((Movie) -> Void)?

    init() {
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

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .background
        setupUI()
        setupActions()
        gradientLayer.colors = [UIColor.clear.cgColor, UIColor.black.cgColor]
        gradientLayer.locations = [0.0, 1.0]
        gradientView.layer.addSublayer(gradientLayer)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateFavoriteButtonState()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if view.bounds.width != lastKnownWidth {
            lastKnownWidth = view.bounds.width
            updateCollectionViewHeight()
        }
        gradientLayer.frame = gradientView.bounds
    }

    func configure(with viewModel: MovieDetailViewModel, movie: Movie) {
        self.viewModel = viewModel
        self.movie = movie

        titleLabel.text = viewModel.title
        subtitleLabel.text = viewModel.genreNames
        descriptionLabel.text = viewModel.overview
        detailsLabel.text = viewModel.detailsText

        posterImageView.kf.indicatorType = .activity
        posterImageView.kf.setImage(with: viewModel.posterURL, options: [.transition(.fade(0.2))])

        let blur = BlurImageProcessor(blurRadius: 3)
        let downsample = DownsamplingImageProcessor(size: CGSize(width: UIScreen.main.bounds.width, height: 600))
        let processor = downsample |> blur
        backgroundBlurImageView.kf.indicatorType = .activity
        backgroundBlurImageView.kf.setImage(
            with: viewModel.posterURL,
            options: [
                .processor(processor),
                .scaleFactor(UIScreen.main.scale),
                .transition(.fade(0.25)),
                .cacheOriginalImage
            ]
        )

        similarCollectionView.reloadData()
        updateFavoriteButtonState()
        view.layoutIfNeeded()
        updateCollectionViewHeight()
    }

    private func setupActions() {
        segmentedControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        watchButton.addTarget(self, action: #selector(watchButtonTapped), for: .touchUpInside)
        favoriteButton.addTarget(self, action: #selector(favoriteButtonTapped), for: .touchUpInside)
        similarMoviesButton.addTarget(self, action: #selector(tabButtonTapped(_:)), for: .touchUpInside)
        detailsButton.addTarget(self, action: #selector(tabButtonTapped(_:)), for: .touchUpInside)
    }

    @objc private func favoriteButtonTapped() {
        guard let movie else { return }
        if FavoritesManager.shared.isFavorite(movie: movie) {
            FavoritesManager.shared.removeFavorite(movie: movie)
        } else {
            FavoritesManager.shared.addFavorite(movie: movie)
        }
        updateFavoriteButtonState()
    }

    @objc private func tabButtonTapped(_ sender: UIButton) {
        let selectedIndex = (sender == similarMoviesButton) ? 0 : 1
        guard selectedIndex != segmentedControl.selectedSegmentIndex else { return }
        segmentedControl.selectedSegmentIndex = selectedIndex
        segmentedControl.sendActions(for: .valueChanged)
    }

    @objc private func segmentChanged() {
        let showSimilar = segmentedControl.selectedSegmentIndex == 0
        if showSimilar {
            underlineLeadingConstraint.constant = 0
        } else {
            let offset = detailsButton.frame.minX - similarMoviesButton.frame.minX
            underlineLeadingConstraint.constant = offset
        }
        UIView.animate(withDuration: 0.35, delay: 0, options: .curveEaseInOut, animations: {
            self.contentView.layoutIfNeeded()
            self.similarCollectionView.alpha = showSimilar ? 1 : 0
            self.detailsLabel.alpha = showSimilar ? 0 : 1
        })
        updateButtonStyles()
    }

    @objc private func watchButtonTapped() { }

    private func updateFavoriteButtonState() {
        guard let movie else { return }
        let isFav = FavoritesManager.shared.isFavorite(movie: movie)
        var config = favoriteButton.configuration ?? UIButton.Configuration.filled()
        if isFav {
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

    private func setupUI() {
        [scrollView, contentView, headerContainerView, backgroundBlurImageView, gradientView, dimView,
         posterImageView, titleLabel, subtitleLabel, descriptionLabel, watchButton, favoriteButton,
         tabButtonsStackView, underlineView, pageContainerView, similarCollectionView, detailsLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }

        headerContainerView.clipsToBounds = true
        backgroundBlurImageView.contentMode = .scaleAspectFill
        backgroundBlurImageView.clipsToBounds = true

        view.addSubview(scrollView)
        scrollView.addSubview(contentView)

        contentView.addSubview(headerContainerView)
        headerContainerView.addSubview(backgroundBlurImageView)
        headerContainerView.addSubview(gradientView)
        headerContainerView.addSubview(dimView)

        headerContainerView.addSubview(posterImageView)
        headerContainerView.addSubview(titleLabel)
        headerContainerView.addSubview(subtitleLabel)
        headerContainerView.addSubview(descriptionLabel)
        headerContainerView.addSubview(watchButton)
        headerContainerView.addSubview(favoriteButton)
        headerContainerView.addSubview(tabButtonsStackView)
        headerContainerView.addSubview(underlineView)

        contentView.addSubview(pageContainerView)
        pageContainerView.backgroundColor = .background
        pageContainerView.addSubview(detailsLabel)
        pageContainerView.addSubview(similarCollectionView)
        similarCollectionView.backgroundColor = .background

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

        var watchConfig = UIButton.Configuration.filled()
        watchConfig.baseBackgroundColor = .white
        watchConfig.baseForegroundColor = .black
        watchConfig.image = UIImage(named: "play_arrow-24px")
        watchConfig.imagePlacement = .leading
        watchConfig.imagePadding = 8
        watchConfig.cornerStyle = .medium
        var watchTitle = AttributedString("Assista")
        watchTitle.font = .boldSystemFont(ofSize: 16)
        watchConfig.attributedTitle = watchTitle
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

        var tabButtonConfig = UIButton.Configuration.plain()
        tabButtonConfig.contentInsets = .zero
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

        similarCollectionViewHeightConstraint = similarCollectionView.heightAnchor.constraint(equalToConstant: 0)
        similarCollectionViewHeightConstraint?.isActive = true
        underlineLeadingConstraint = underlineView.leadingAnchor.constraint(equalTo: similarMoviesButton.leadingAnchor)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),

            headerContainerView.topAnchor.constraint(equalTo: contentView.topAnchor),
            headerContainerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            headerContainerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),

            backgroundBlurImageView.topAnchor.constraint(equalTo: headerContainerView.topAnchor),
            backgroundBlurImageView.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor),
            backgroundBlurImageView.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor),
            backgroundBlurImageView.bottomAnchor.constraint(equalTo: headerContainerView.bottomAnchor),

            gradientView.topAnchor.constraint(equalTo: headerContainerView.topAnchor),
            gradientView.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor),
            gradientView.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor),
            gradientView.bottomAnchor.constraint(equalTo: headerContainerView.bottomAnchor),

            dimView.topAnchor.constraint(equalTo: headerContainerView.topAnchor),
            dimView.leadingAnchor.constraint(equalTo: headerContainerView.leadingAnchor),
            dimView.trailingAnchor.constraint(equalTo: headerContainerView.trailingAnchor),
            dimView.bottomAnchor.constraint(equalTo: headerContainerView.bottomAnchor),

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

        headerContainerView.bottomAnchor.constraint(equalTo: underlineView.bottomAnchor, constant: 16).isActive = true

        similarCollectionView.alpha = 1
        detailsLabel.alpha = 0
        updateButtonStyles()
    }
}

extension MovieDetailViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        viewModel?.similar.count ?? 0
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard
            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: MovieCollectionViewCell.identifier,
                for: indexPath
            ) as? MovieCollectionViewCell,
            let movie = viewModel?.similar[indexPath.row]
        else {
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

