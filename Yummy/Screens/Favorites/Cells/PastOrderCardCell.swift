import UIKit

/// Широкая карточка прошлого заказа: миниатюра, название и ресторан,
/// статус «Delivered», сумма и кнопка повтора заказа.
final class PastOrderCardCell: UICollectionViewCell {

    static let reuseID = "PastOrderCardCell"

    var onReorder: (() -> Void)?

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true   // «Today, 19:30»
        return formatter
    }()

    private let thumbnail: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = 12
        iv.backgroundColor = .tertiarySystemBackground
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline).withWeight(.bold)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let detailLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let statusBadge: UILabel = {
        let label = UILabel()
        label.text = "  " + String(localized: "Delivered") + "  "
        label.font = .systemFont(ofSize: 11, weight: .semibold)
        label.textColor = .systemPink
        label.backgroundColor = .systemPink.withAlphaComponent(0.15)
        label.layer.cornerRadius = 9
        label.layer.masksToBounds = true
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let priceLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline).withWeight(.heavy)
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var reorderButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "arrow.clockwise", withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)), for: .normal)
        button.tintColor = .systemPink
        button.backgroundColor = .systemBackground
        button.layer.cornerRadius = 18
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.systemPink.withAlphaComponent(0.4).cgColor
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(reorderTapped), for: .touchUpInside)
        return button
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with order: PastOrder) {
        let first = order.items.first
        nameLabel.text = first?.name ?? String(localized: "Order")
        let brand = first?.restaurantName ?? ""
        detailLabel.text = "\(brand) • \(Self.dateFormatter.string(from: order.date))"
        priceLabel.text = String(format: "$%.2f", order.totalPrice)
        thumbnail.setRemoteImage(first?.img ?? "")
    }

    private func configureLayout() {
        contentView.backgroundColor = .secondarySystemBackground
        contentView.layer.cornerRadius = 16
        contentView.layer.masksToBounds = true

        let textStack = UIStackView(arrangedSubviews: [nameLabel, detailLabel])
        textStack.axis = .vertical
        textStack.spacing = 3
        textStack.translatesAutoresizingMaskIntoConstraints = false

        let trailingStack = UIStackView(arrangedSubviews: [statusBadge, priceLabel])
        trailingStack.axis = .vertical
        trailingStack.spacing = 6
        trailingStack.alignment = .trailing
        trailingStack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(thumbnail)
        contentView.addSubview(textStack)
        contentView.addSubview(trailingStack)
        contentView.addSubview(reorderButton)

        NSLayoutConstraint.activate([
            thumbnail.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            thumbnail.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            thumbnail.widthAnchor.constraint(equalToConstant: 52),
            thumbnail.heightAnchor.constraint(equalToConstant: 52),

            textStack.leadingAnchor.constraint(equalTo: thumbnail.trailingAnchor, constant: 12),
            textStack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            textStack.trailingAnchor.constraint(lessThanOrEqualTo: trailingStack.leadingAnchor, constant: -8),

            trailingStack.trailingAnchor.constraint(equalTo: reorderButton.leadingAnchor, constant: -12),
            trailingStack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),

            reorderButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            reorderButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            reorderButton.widthAnchor.constraint(equalToConstant: 36),
            reorderButton.heightAnchor.constraint(equalToConstant: 36),

            statusBadge.heightAnchor.constraint(equalToConstant: 20)
        ])
    }

    @objc private func reorderTapped() { onReorder?() }

    override func prepareForReuse() {
        super.prepareForReuse()
        thumbnail.image = nil
        nameLabel.text = nil
        detailLabel.text = nil
        priceLabel.text = nil
        onReorder = nil
    }
}

private extension UIFont {
    func withWeight(_ weight: UIFont.Weight) -> UIFont {
        let descriptor = fontDescriptor.addingAttributes([
            .traits: [UIFontDescriptor.TraitKey.weight: weight]
        ])
        return UIFont(descriptor: descriptor, size: pointSize)
    }
}
