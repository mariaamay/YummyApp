import UIKit

/// Экран избранного (UIKit). Кастомная шапка с профилем и сегмент-контролом,
/// карусель рекомендаций, карточка-приветствие со статистикой, избранное и
/// прошлые заказы — всё на `UICollectionViewCompositionalLayout` + diffable.
final class FavoritesViewController: UIViewController {

    private static let globalHeaderKind = "FavoritesGlobalHeader"

    private enum Section: Int {
        case recommendations
        case greeting
        case favorites
        case pastOrders

        var title: String {
            switch self {
            case .recommendations: return String(localized: "Recommended for you")
            case .greeting:        return ""
            case .favorites:       return String(localized: "Your favorites") + " ❤️"
            case .pastOrders:      return String(localized: "Your past orders")
            }
        }
    }

    private enum Item: Hashable {
        case recommendation(FoodItem)
        case greeting
        case favorite(FoodItem)
        case pastOrder(PastOrder)
    }

    private let viewModel: FavoritesViewModel
    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<Section, Item>!
    private weak var headerView: FavoritesHeaderView?

    private lazy var emptyLabel: UILabel = {
        let label = UILabel()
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
        view.backgroundColor = .systemBackground
        configureCollectionView()
        configureDataSource()
        configureEmptyState()

        viewModel.onChange = { [weak self] in self?.applySnapshot() }
        viewModel.onRecommendationsChange = { [weak self] in self?.applySnapshot() }
        applySnapshot()
        viewModel.screenViewed()

        Task { await viewModel.loadRecommendations() }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Своя шапка → системный навбар не нужен.
        navigationController?.setNavigationBarHidden(true, animated: animated)
        // Счётчики в корзине могли измениться на других экранах.
        applySnapshot()
    }

    // MARK: - Setup

    private func configureCollectionView() {
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
        collectionView.backgroundColor = .systemBackground
        collectionView.alwaysBounceVertical = true
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.delegate = self
        collectionView.register(RecommendationCardCell.self, forCellWithReuseIdentifier: RecommendationCardCell.reuseID)
        collectionView.register(PastOrderCardCell.self, forCellWithReuseIdentifier: PastOrderCardCell.reuseID)
        collectionView.register(GreetingCardCell.self, forCellWithReuseIdentifier: GreetingCardCell.reuseID)
        collectionView.register(
            SectionHeaderView.self,
            forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
            withReuseIdentifier: SectionHeaderView.reuseID
        )
        collectionView.register(
            FavoritesHeaderView.self,
            forSupplementaryViewOfKind: Self.globalHeaderKind,
            withReuseIdentifier: FavoritesHeaderView.reuseID
        )
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func makeLayout() -> UICollectionViewLayout {
        let config = UICollectionViewCompositionalLayoutConfiguration()
        let globalHeaderSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1),
            heightDimension: .estimated(220)
        )
        config.boundarySupplementaryItems = [
            NSCollectionLayoutBoundarySupplementaryItem(
                layoutSize: globalHeaderSize,
                elementKind: Self.globalHeaderKind,
                alignment: .top
            )
        ]

        return UICollectionViewCompositionalLayout(
            sectionProvider: { [weak self] sectionIndex, _ in
                let section = self?.dataSource.sectionIdentifier(for: sectionIndex) ?? .recommendations
                return self?.makeSection(for: section)
            },
            configuration: config
        )
    }

    private func makeSection(for section: Section) -> NSCollectionLayoutSection {
        switch section {
        case .greeting:
            return makeGreetingSection()
        case .pastOrders:
            return makeCarouselSection(
                itemSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(0.9), heightDimension: .absolute(78)),
                withHeader: true
            )
        case .recommendations, .favorites:
            return makeCarouselSection(
                itemSize: NSCollectionLayoutSize(widthDimension: .absolute(165), heightDimension: .absolute(212)),
                withHeader: true
            )
        }
    }

    private func makeCarouselSection(itemSize: NSCollectionLayoutSize, withHeader: Bool) -> NSCollectionLayoutSection {
        let item = NSCollectionLayoutItem(layoutSize: itemSize)
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: itemSize, subitems: [item])

        let section = NSCollectionLayoutSection(group: group)
        section.orthogonalScrollingBehavior = .continuous
        section.interGroupSpacing = 12
        section.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 20, trailing: 16)

        if withHeader {
            section.boundarySupplementaryItems = [makeHeaderItem()]
        }
        return section
    }

    private func makeGreetingSection() -> NSCollectionLayoutSection {
        let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(150))
        let item = NSCollectionLayoutItem(layoutSize: size)
        let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 20, trailing: 16)
        return section
    }

    private func makeHeaderItem() -> NSCollectionLayoutBoundarySupplementaryItem {
        let headerSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(44))
        return NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: headerSize,
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )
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
            case .greeting:
                return self?.greetingCell(collectionView, indexPath: indexPath)
            case .pastOrder(let order):
                let cell = collectionView.dequeueReusableCell(
                    withReuseIdentifier: PastOrderCardCell.reuseID, for: indexPath
                ) as! PastOrderCardCell
                cell.configure(with: order)
                cell.onReorder = { [weak self] in self?.viewModel.reorder(order) }
                return cell
            }
        }

        dataSource.supplementaryViewProvider = { [weak self] collectionView, kind, indexPath in
            guard let self else { return nil }
            if kind == Self.globalHeaderKind {
                return self.globalHeader(collectionView, indexPath: indexPath)
            }
            let header = collectionView.dequeueReusableSupplementaryView(
                ofKind: kind, withReuseIdentifier: SectionHeaderView.reuseID, for: indexPath
            ) as! SectionHeaderView
            if let section = self.dataSource.sectionIdentifier(for: indexPath.section) {
                header.configure(title: section.title)
                header.onSeeAll = { [weak self] in self?.seeAll(for: section) }
            }
            return header
        }
    }

    private func globalHeader(_ collectionView: UICollectionView, indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(
            ofKind: Self.globalHeaderKind, withReuseIdentifier: FavoritesHeaderView.reuseID, for: indexPath
        ) as! FavoritesHeaderView
        header.configure(selectedTab: viewModel.selectedTab, points: viewModel.loyaltyPoints)
        header.onProfileTap = { [weak self] in self?.viewModel.showProfile() }
        header.onSelectTab = { [weak self] tab in self?.selectTab(tab) }
        headerView = header
        return header
    }

    private func foodCell(_ collectionView: UICollectionView,
                          indexPath: IndexPath,
                          food: FoodItem,
                          reason: RecommendationReason?) -> RecommendationCardCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: RecommendationCardCell.reuseID, for: indexPath
        ) as! RecommendationCardCell
        cell.configure(
            with: food,
            isFavorite: viewModel.isFavorite(food),
            reason: reason,
            orderCount: viewModel.orderCount(food)
        )
        cell.onFavoriteTap = { [weak self] in self?.viewModel.toggleFavorite(food) }
        cell.onAddTap = { [weak self, weak cell] in
            let count = self?.viewModel.addToOrder(food) ?? 0
            cell?.setOrderCount(count)
        }
        cell.onRemoveTap = { [weak self, weak cell] in
            let count = self?.viewModel.decrementOrder(food) ?? 0
            cell?.setOrderCount(count)
        }
        return cell
    }

    private func greetingCell(_ collectionView: UICollectionView, indexPath: IndexPath) -> GreetingCardCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: GreetingCardCell.reuseID, for: indexPath
        ) as! GreetingCardCell
        cell.configure(
            title: viewModel.greetingTitle,
            subtitle: viewModel.greetingSubtitle,
            orders: viewModel.orderCountText,
            spent: viewModel.totalSpentText,
            level: viewModel.loyaltyLevel.title
        )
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
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()

        let favorites = viewModel.items.map(Item.favorite)
        let pastOrders = viewModel.pastOrders.map(Item.pastOrder)
        let recommendations = viewModel.recommendations.map(Item.recommendation)

        switch viewModel.selectedTab {
        case .forYou:
            if !recommendations.isEmpty {
                snapshot.appendSections([.recommendations])
                snapshot.appendItems(recommendations, toSection: .recommendations)
            }
            snapshot.appendSections([.greeting])
            snapshot.appendItems([.greeting], toSection: .greeting)
            if !favorites.isEmpty {
                snapshot.appendSections([.favorites])
                snapshot.appendItems(favorites, toSection: .favorites)
            }
            if !pastOrders.isEmpty {
                snapshot.appendSections([.pastOrders])
                snapshot.appendItems(pastOrders, toSection: .pastOrders)
            }
        case .liked:
            if !favorites.isEmpty {
                snapshot.appendSections([.favorites])
                snapshot.appendItems(favorites, toSection: .favorites)
            }
        case .pastOrders:
            if !pastOrders.isEmpty {
                snapshot.appendSections([.pastOrders])
                snapshot.appendItems(pastOrders, toSection: .pastOrders)
            }
        case .collections:
            break
        }

        dataSource.apply(snapshot, animatingDifferences: true)
        updateEmptyState(isEmpty: snapshot.numberOfItems == 0)
    }

    private func updateEmptyState(isEmpty: Bool) {
        emptyLabel.isHidden = !isEmpty
        switch viewModel.selectedTab {
        case .collections:
            emptyLabel.text = String(localized: "Collections coming soon")
        case .liked:
            emptyLabel.text = String(localized: "You have no favorites yet.\nTap the heart on a dish to save it.")
        case .pastOrders:
            emptyLabel.text = String(localized: "No past orders yet.\nPlace an order to see it here.")
        case .forYou:
            emptyLabel.text = String(localized: "You have no favorites yet.\nTap the heart on a dish to save it.")
        }
    }

    // MARK: - Actions

    private func selectTab(_ tab: FavoritesTabFilter) {
        guard viewModel.selectedTab != tab else { return }
        viewModel.selectedTab = tab
        applySnapshot()
    }

    private func seeAll(for section: Section) {
        switch section {
        case .favorites:  switchTab(to: .liked)
        case .pastOrders: switchTab(to: .pastOrders)
        default: break
        }
    }

    private func switchTab(to tab: FavoritesTabFilter) {
        selectTab(tab)
        headerView?.configure(selectedTab: tab, points: viewModel.loyaltyPoints)
    }
}

// MARK: - UICollectionViewDelegate

extension FavoritesViewController: UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let item = dataSource.itemIdentifier(for: indexPath) else { return }
        switch item {
        case .favorite(let food), .recommendation(let food):
            let count = viewModel.addToOrder(food)
            (collectionView.cellForItem(at: indexPath) as? RecommendationCardCell)?.setOrderCount(count)
        case .pastOrder(let order):
            viewModel.reorder(order)
        case .greeting:
            break
        }
    }
}
