import UIKit

/// Яркая карточка-приветствие со сводной статистикой (заказы / потрачено / уровень).
final class GreetingCardCell: UICollectionViewCell {

    static let reuseID = "GreetingCardCell"

    private let gradientLayer: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [
            UIColor.systemPink.withAlphaComponent(0.18).cgColor,
            UIColor.systemPink.withAlphaComponent(0.06).cgColor
        ]
        layer.startPoint = CGPoint(x: 0, y: 0)
        layer.endPoint = CGPoint(x: 1, y: 1)
        return layer
    }()

    private let mascotLabel: UILabel = {
        let label = UILabel()
        label.text = "🍲"
        label.font = .systemFont(ofSize: 52)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline).withWeight(.bold)
        label.numberOfLines = 1
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        label.numberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let statsStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 8
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .clear
        contentView.layer.cornerRadius = 20
        contentView.layer.masksToBounds = true
        contentView.layer.insertSublayer(gradientLayer, at: 0)
        configureLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = contentView.bounds
    }

    func configure(title: String, subtitle: String, orders: String, spent: String, level: String) {
        titleLabel.text = title
        subtitleLabel.text = subtitle

        statsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        statsStack.addArrangedSubview(makeChip(icon: "bag.fill", value: orders, title: String(localized: "Orders")))
        statsStack.addArrangedSubview(makeChip(icon: "flame.fill", value: spent, title: String(localized: "Spent")))
        statsStack.addArrangedSubview(makeChip(icon: "star.fill", value: level, title: String(localized: "Your level")))
    }

    private func configureLayout() {
        let topRow = UIStackView(arrangedSubviews: [mascotLabel, makeTextColumn()])
        topRow.axis = .horizontal
        topRow.spacing = 14
        topRow.alignment = .center
        topRow.translatesAutoresizingMaskIntoConstraints = false

        let column = UIStackView(arrangedSubviews: [topRow, statsStack])
        column.axis = .vertical
        column.spacing = 16
        column.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(column)

        NSLayoutConstraint.activate([
            mascotLabel.widthAnchor.constraint(equalToConstant: 64),
            column.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 18),
            column.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 18),
            column.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -18),
            column.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -18)
        ])
    }

    private func makeTextColumn() -> UIStackView {
        let stack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        stack.axis = .vertical
        stack.spacing = 4
        return stack
    }

    private func makeChip(icon: String, value: String, title: String) -> UIView {
        let container = UIView()
        container.backgroundColor = .systemBackground.withAlphaComponent(0.7)
        container.layer.cornerRadius = 12
        container.translatesAutoresizingMaskIntoConstraints = false

        let iconView = UIImageView(image: UIImage(systemName: icon))
        iconView.tintColor = .systemPink
        iconView.contentMode = .scaleAspectFit
        iconView.setContentHuggingPriority(.required, for: .horizontal)

        let valueLabel = UILabel()
        valueLabel.text = value
        valueLabel.font = .systemFont(ofSize: 13, weight: .bold)
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.6
        valueLabel.lineBreakMode = .byTruncatingTail

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 11)
        titleLabel.textColor = .secondaryLabel

        let textStack = UIStackView(arrangedSubviews: [valueLabel, titleLabel])
        textStack.axis = .vertical
        textStack.spacing = 0

        let row = UIStackView(arrangedSubviews: [iconView, textStack])
        row.axis = .horizontal
        row.spacing = 6
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)

        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 16),
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 10),
            row.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -8)
        ])
        return container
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
