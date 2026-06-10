import UIKit

/// Экран избранного (UIKit). Состоит из горизонтальных каруселей:
/// «Your Favorites» и «Recommended for you» — на `UICollectionViewCompositionalLayout`
/// с `orthogonalScrollingBehavior = .continuous` в каждой секции.
final class FavoritesViewController: UIViewController {

    private enum Section: Int {
        case favorites
        case recommendations

        var title: String {
            switch self {
            case .favorites: return "Your Favorites"
            case .recommendations: return "Recommended for you"
            }
        }
    }

    private let viewModel: FavoritesViewModel
    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<Section, FoodItem>!

    private lazy var emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "You have no favorites yet.\nTap the heart on a dish to save it."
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
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Reorder",
            style: .plain,
            target: self,
            action: #selector(reorderTapped)
        )
        navigationItem.rightBarButtonItem?.tintColor = .brandPrimaryUIKit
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
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { _, _ in
            let itemSize = NSCollectionLayoutSize(
                widthDimension: .absolute(150),
                heightDimension: .absolute(185)
            )
            let item = NSCollectionLayoutItem(layoutSize: itemSize)

            let group = NSCollectionLayoutGroup.horizontal(layoutSize: itemSize, subitems: [item])

            let section = NSCollectionLayoutSection(group: group)
            section.orthogonalScrollingBehavior = .continuous
            section.interGroupSpacing = 12
            section.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 24, trailing: 16)

            let headerSize = NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1),
                heightDimension: .estimated(34)
            )
            let header = NSCollectionLayoutBoundarySupplementaryItem(
                layoutSize: headerSize,
                elementKind: UICollectionView.elementKindSectionHeader,
                alignment: .top
            )
            section.boundarySupplementaryItems = [header]
            return section
        }
    }

    private func configureDataSource() {
        dataSource = UICollectionViewDiffableDataSource<Section, FoodItem>(
            collectionView: collectionView
        ) { [weak self] collectionView, indexPath, item in
            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: RecommendationCardCell.reuseID,
                for: indexPath
            ) as! RecommendationCardCell
            cell.configure(with: item, isFavorite: self?.viewModel.isFavorite(item) ?? false)
            cell.onFavoriteTap = { [weak self] in
                self?.viewModel.toggleFavorite(item)
            }
            return cell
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
        let favorites = viewModel.items
        let recommendations = viewModel.visibleRecommendations

        var snapshot = NSDiffableDataSourceSnapshot<Section, FoodItem>()
        if !favorites.isEmpty {
            snapshot.appendSections([.favorites])
            snapshot.appendItems(favorites, toSection: .favorites)
        }
        if !recommendations.isEmpty {
            snapshot.appendSections([.recommendations])
            snapshot.appendItems(recommendations, toSection: .recommendations)
        }
        dataSource.apply(snapshot, animatingDifferences: true)

        emptyLabel.isHidden = !(favorites.isEmpty && recommendations.isEmpty)
    }

    // MARK: - Actions

    @objc private func reorderTapped() {
        viewModel.showReorder()
    }
}

// MARK: - UICollectionViewDelegate

extension FavoritesViewController: UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let item = dataSource.itemIdentifier(for: indexPath) else { return }
        let name = viewModel.addToOrder(item)
        presentAddedAlert(itemName: name)
    }

    private func presentAddedAlert(itemName: String) {
        let alert = UIAlertController(
            title: "Added to Order",
            message: "\(itemName) was added to your order.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
