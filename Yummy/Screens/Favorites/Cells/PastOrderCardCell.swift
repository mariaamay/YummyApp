import UIKit

/// Карточка прошлого заказа: дата, состав (миниатюры блюд) и сумма —
/// чтобы было наглядно видно, что пользователь заказывал.
final class PastOrderCardCell: UICollectionViewCell {

    static let reuseID = "PastOrderCardCell"

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private let maxThumbnails = 4

    private let dateLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline).withWeight(.semibold)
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

    private let thumbnailsStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with order: PastOrder) {
        dateLabel.text = Self.dateFormatter.string(from: order.date)
        let itemsText = String(localized: "\(order.itemCount) items")
        detailLabel.text = String(format: "%@ • $%.2f", itemsText, order.totalPrice)

        thumbnailsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for item in order.items.prefix(maxThumbnails) {
            thumbnailsStack.addArrangedSubview(makeThumbnail(urlString: item.img))
        }
        let overflow = order.items.count - maxThumbnails
        if overflow > 0 {
            thumbnailsStack.addArrangedSubview(makeOverflowBadge(count: overflow))
        }
    }

    private func makeThumbnail(urlString: String) -> UIImageView {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 8
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.widthAnchor.constraint(equalToConstant: 44).isActive = true
        imageView.heightAnchor.constraint(equalToConstant: 44).isActive = true
        imageView.setRemoteImage(urlString)
        return imageView
    }

    private func makeOverflowBadge(count: Int) -> UIView {
        let label = UILabel()
        label.text = "+\(count)"
        label.font = .preferredFont(forTextStyle: .subheadline).withWeight(.semibold)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        label.widthAnchor.constraint(equalToConstant: 36).isActive = true
        return label
    }

    private func configureLayout() {
        contentView.backgroundColor = .secondarySystemBackground
        contentView.layer.cornerRadius = 16
        contentView.layer.masksToBounds = true

        let stack = UIStackView(arrangedSubviews: [dateLabel, thumbnailsStack, detailLabel])
        stack.axis = .vertical
        stack.spacing = 10
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),
            stack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            stack.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -12)
        ])
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        dateLabel.text = nil
        detailLabel.text = nil
        thumbnailsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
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
