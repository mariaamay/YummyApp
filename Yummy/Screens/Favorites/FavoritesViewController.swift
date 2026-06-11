import UIKit

/// Экран избранного (UIKit). Горизонтальные карусели на
/// `UICollectionViewCompositionalLayout`: избранное, прошлые заказы (с составом)
/// и рекомендации. В навбаре справа — иконка профиля.
final class FavoritesViewController: UIViewController {

    private enum Section: Int {
        case favorites
        case pastOrders
        case recommendations

        var title: String {
            switch self {
            case .favorites: return String(localized: "Your Favorites ♥️")
            case .pastOrders: return String(localized: "Your past orders")
            case .recommendations: return String(localized: "Recommended for you")
            }
        }
    }

    private enum Item: Hashable {
        // Разделяем по секциям: одно и то же блюдо может быть и в избранном,
        // и в рекомендациях — это разные идентификаторы (иначе diffable падает).
        case favorite(FoodItem)
        case recommendation(FoodItem)
        case pastOrder(PastOrder)
    }

    private let viewModel: FavoritesViewModel
    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<Section, Item>!

    private lazy var emptyLabel: UILabel = {
        let label = UILabel()
        label.text = String(localized: "You have no favorites yet.\nTap the heart on a dish to save it.")
        label.numberOfLines = 0
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.font = .preferredFont(forTextStyle: .body)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    init(viewModel: FavoritesViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = viewModel.title
        view.backgroundColor = .systemBackground
        configureNavigationBar()
        configureCollectionView()
        configureDataSource()
        configureEmptyState()

        viewModel.onChange = { [weak self] in self?.applySnapshot() }
        viewModel.onRecommendationsChange = { [weak self] in self?.applySnapshot() }
        applySnapshot()

        Task { await viewModel.loadRecommendations() }
    }

    // MARK: - Setup

    private func configureNavigationBar() {
        // Крупная иконка профиля — встаёт наравне с large-title «Favorites».
        let button = UIButton(type: .system)
        button.setImage(
            UIImage(systemName: "person.crop.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 32)),
            for: .normal
        )
        button.tintColor = .brandPrimaryUIKit
        button.addTarget(self, action: #selector(profileTapped), for: .touchUpInside)
        navigationItem.rightBarButtonItem = UIBarButtonItem(customView: button)
    }

    private func configureCollectionView() {
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
        collectionView.backgroundColor = .systemBackground
        collectionView.alwaysBounceVertical = true
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.delegate = self
        collectionView.register(
            RecommendationCardCell.self,
            forCellWithReuseIdentifier: RecommendationCardCell.reuseID
        )
        collectionView.register(
            SectionHeaderView.self,
            forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
            withReuseIdentifier: SectionHeaderView.reuseID
        )
        collectionView.register(
            PastOrderCardCell.self,
            forCellWithReuseIdentifier: PastOrderCardCell.reuseID
        )
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { [weak self] sectionIndex, _ in
            let section = self?.dataSource.sectionIdentifier(for: sectionIndex) ?? .favorites
            return self?.makeSection(for: section)
        }
    }

    private func makeSection(for section: Section) -> NSCollectionLayoutSection {
        let size: NSCollectionLayoutSize
        switch section {
        case .pastOrders:
            size = NSCollectionLayoutSize(widthDimension: .absolute(260), heightDimension: .absolute(150))
        case .favorites, .recommendations:
            size = NSCollectionLayoutSize(widthDimension: .absolute(150), heightDimension: .absolute(185))
        }

        let item = NSCollectionLayoutItem(layoutSize: size)
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: size, subitems: [item])

        let layoutSection = NSCollectionLayoutSection(group: group)
        layoutSection.orthogonalScrollingBehavior = .continuous
        layoutSection.interGroupSpacing = 12
        layoutSection.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 24, trailing: 16)

        let headerSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1),
            heightDimension: .estimated(44)
        )
        let header = NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: headerSize,
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )
        layoutSection.boundarySupplementaryItems = [header]
        return layoutSection
    }

    private func configureDataSource() {
        dataSource = UICollectionViewDiffableDataSource<Section, Item>(
            collectionView: collectionView
        ) { [weak self] collectionView, indexPath, item in
            switch item {
            case .favorite(let food):
                return self?.foodCell(collectionView, indexPath: indexPath, food: food, reason: nil)
            case .recommendation(let food):
                let reason = self?.viewModel.recommendationReason(for: food, at: indexPath.item)
                return self?.foodCell(collectionView, indexPath: indexPath, food: food, reason: reason)
            case .pastOrder(let order):
                let cell = collectionView.dequeueReusableCell(
                    withReuseIdentifier: PastOrderCardCell.reuseID,
                    for: indexPath
                ) as! PastOrderCardCell
                cell.configure(with: order)
                return cell
            }
        }

        dataSource.supplementaryViewProvider = { [weak self] collectionView, _, indexPath in
            let header = collectionView.dequeueReusableSupplementaryView(
                ofKind: UICollectionView.elementKindSectionHeader,
                withReuseIdentifier: SectionHeaderView.reuseID,
                for: indexPath
            ) as! SectionHeaderView
            if let section = self?.dataSource.sectionIdentifier(for: indexPath.section) {
                header.configure(title: section.title)
            }
            return header
        }
    }

    private func foodCell(_ collectionView: UICollectionView,
                          indexPath: IndexPath,
                          food: FoodItem,
                          reason: RecommendationReason?) -> RecommendationCardCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: RecommendationCardCell.reuseID,
            for: indexPath
        ) as! RecommendationCardCell
        cell.configure(with: food, isFavorite: viewModel.isFavorite(food), reason: reason)
        cell.onFavoriteTap = { [weak self] in self?.viewModel.toggleFavorite(food) }
        cell.onAddTap = { [weak self] in self?.addFoodToOrder(food) }
        return cell
    }

    private func configureEmptyState() {
        view.addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 32),
            emptyLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -32)
        ])
    }

    // MARK: - Snapshot

    private func applySnapshot() {
        let favorites = viewModel.items.map(Item.favorite)
        let pastOrders = viewModel.pastOrders.map(Item.pastOrder)
        // Не фильтруем залайканное — после лайка карточка остаётся в рекомендациях.
        let recommendations = viewModel.recommendations.map(Item.recommendation)

        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        if !recommendations.isEmpty {
            snapshot.appendSections([.recommendations])
            snapshot.appendItems(recommendations, toSection: .recommendations)
        }
        if !favorites.isEmpty {
            snapshot.appendSections([.favorites])
            snapshot.appendItems(favorites, toSection: .favorites)
        }
        if !pastOrders.isEmpty {
            snapshot.appendSections([.pastOrders])
            snapshot.appendItems(pastOrders, toSection: .pastOrders)
        }
        dataSource.apply(snapshot, animatingDifferences: true)

        emptyLabel.isHidden = !(favorites.isEmpty && pastOrders.isEmpty && recommendations.isEmpty)
    }

    // MARK: - Actions

    @objc private func profileTapped() {
        viewModel.showProfile()
    }

    private func addFoodToOrder(_ food: FoodItem) {
        let name = viewModel.addToOrder(food)
        presentAlert(
            title: String(localized: "Added to Order"),
            message: String(localized: "\(name) was added to your order.")
        )
    }
}

// MARK: - UICollectionViewDelegate

extension FavoritesViewController: UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let item = dataSource.itemIdentifier(for: indexPath) else { return }
        switch item {
        case .favorite(let food), .recommendation(let food):
            let name = viewModel.addToOrder(food)
            presentAlert(
                title: String(localized: "Added to Order"),
                message: String(localized: "\(name) was added to your order.")
            )
        case .pastOrder(let order):
            let count = viewModel.reorder(order)
            presentAlert(
                title: String(localized: "Added to Order"),
                message: String(localized: "\(count) items added to your order.")
            )
        }
    }

    private func presentAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
        present(alert, animated: true)
    }
}
