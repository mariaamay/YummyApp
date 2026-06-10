import UIKit

/// Экран повтора заказов (UIKit). Список прошлых заказов + крупная кнопка
/// «Заказать как в прошлый раз» для самого свежего.
final class ReorderViewController: UIViewController {

    private enum Section { case main }

    private let viewModel: ReorderViewModel
    private var tableView: UITableView!
    private var dataSource: UITableViewDiffableDataSource<Section, PastOrder>!

    private lazy var repeatLastButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = viewModel.repeatLastButtonTitle
        config.baseBackgroundColor = .brandPrimaryUIKit
        config.cornerStyle = .large
        config.buttonSize = .large
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(repeatLastTapped), for: .touchUpInside)
        return button
    }()

    private lazy var emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "No past orders yet.\nPlace an order to see it here."
        label.numberOfLines = 0
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.font = .preferredFont(forTextStyle: .body)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    init(viewModel: ReorderViewModel) {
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
        configureTableView()
        configureHeader()
        configureDataSource()
        configureEmptyState()

        viewModel.onChange = { [weak self] in self?.applySnapshot() }
        applySnapshot()
    }

    // MARK: - Setup

    private func configureTableView() {
        tableView = UITableView(frame: .zero, style: .plain)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.register(PastOrderTableCell.self, forCellReuseIdentifier: PastOrderTableCell.reuseID)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 64
        tableView.delegate = self
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func configureHeader() {
        let container = UIView()
        container.addSubview(repeatLastButton)
        NSLayoutConstraint.activate([
            repeatLastButton.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            repeatLastButton.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            repeatLastButton.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            repeatLastButton.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8)
        ])
        sizeTableHeader(container)
        tableView.tableHeaderView = container
    }

    private func sizeTableHeader(_ header: UIView) {
        header.translatesAutoresizingMaskIntoConstraints = true
        let width = view.bounds.width
        let height = header.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        header.frame = CGRect(x: 0, y: 0, width: width, height: height)
    }

    private func configureDataSource() {
        dataSource = UITableViewDiffableDataSource<Section, PastOrder>(
            tableView: tableView
        ) { tableView, indexPath, order in
            let cell = tableView.dequeueReusableCell(
                withIdentifier: PastOrderTableCell.reuseID,
                for: indexPath
            ) as! PastOrderTableCell
            cell.configure(with: order)
            return cell
        }
        dataSource.defaultRowAnimation = .fade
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
        var snapshot = NSDiffableDataSourceSnapshot<Section, PastOrder>()
        snapshot.appendSections([.main])
        snapshot.appendItems(viewModel.orders, toSection: .main)
        dataSource.apply(snapshot, animatingDifferences: true)

        emptyLabel.isHidden = viewModel.hasOrders
        repeatLastButton.isEnabled = viewModel.hasOrders
        tableView.tableHeaderView?.isHidden = !viewModel.hasOrders
    }

    // MARK: - Actions

    @objc private func repeatLastTapped() {
        let count = viewModel.repeatLast()
        guard count > 0 else { return }
        presentReorderedAlert(count: count)
    }
}

// MARK: - UITableViewDelegate

extension ReorderViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let reorder = UIContextualAction(style: .normal, title: "Reorder") { [weak self] _, _, completion in
            guard let self else { completion(false); return }
            let count = self.viewModel.reorder(at: indexPath.row)
            if count > 0 { self.presentReorderedAlert(count: count) }
            completion(true)
        }
        reorder.backgroundColor = .brandPrimaryUIKit
        return UISwipeActionsConfiguration(actions: [reorder])
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let count = viewModel.reorder(at: indexPath.row)
        if count > 0 { presentReorderedAlert(count: count) }
    }

    private func presentReorderedAlert(count: Int) {
        let alert = UIAlertController(
            title: "Added to Order",
            message: "\(count) item\(count == 1 ? "" : "s") added to your order.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
