import UIKit

/// Карточка блюда в горизонтальной карусели (избранное / рекомендации).
final class RecommendationCardCell: UICollectionViewCell {

    static let reuseID = "RecommendationCardCell"

    /// Колбэк нажатия на сердечко (лайк/анлайк).
    var onFavoriteTap: (() -> Void)?
    /// Колбэк нажатия на «плюс» — добавить в заказ.
    var onAddTap: (() -> Void)?

    private var isFavorited = false

    private let foodImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = 12
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline).withWeight(.bold)
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let ratingLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption1)
        label.textColor = .secondaryLabel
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

    /// Плашка с причиной рекомендации (только для секции рекомендаций).
    private let reasonBadge: UIView = {
        let view = UIView()
        view.backgroundColor = .brandPrimaryUIKit
        view.layer.cornerRadius = 10
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let reasonLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 10, weight: .medium)
        label.textColor = .white
        label.numberOfLines = 2
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        label.lineBreakMode = .byTruncatingTail
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var favoriteButton: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .systemRed
        button.backgroundColor = .systemBackground.withAlphaComponent(0.85)
        button.layer.cornerRadius = 10
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(favoriteTapped), for: .touchUpInside)
        return button
    }()

    private lazy var addButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(
            UIImage(systemName: "plus", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14)),
            for: .normal
        )
        button.tintColor = .systemPink
        button.backgroundColor = .systemPink.withAlphaComponent(0.2)
        button.layer.cornerRadius = 10
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(addTapped), for: .touchUpInside)
        return button
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// `reason` != nil — показываем плашку причины (рекомендации); nil — скрываем (избранное).
    func configure(with item: FoodItem, isFavorite: Bool, reason: RecommendationReason? = nil) {
        nameLabel.text = item.name
        ratingLabel.text = "★ \(item.rate)"
        priceLabel.text = String(format: "$%.2f", item.price)
        foodImageView.setRemoteImage(item.img)
        isFavorited = isFavorite
        updateFavoriteImage()

        if let reason {
            reasonLabel.text = reason.text
            reasonBadge.backgroundColor = Self.badgeColor(for: reason)
            reasonBadge.isHidden = false
        } else {
            reasonBadge.isHidden = true
        }
    }

    /// Разные полупрозрачные цвета плашек под тип причины.
    private static func badgeColor(for reason: RecommendationReason) -> UIColor {
        let base: UIColor
        switch reason {
        case .becauseYouLove: base = .systemPink
        case .popular: base = .systemRed
        case .breakfast: base = .systemOrange
        case .lunch: base = .systemGreen
        case .dinner: base = .systemIndigo
        }
        return base.withAlphaComponent(0.8)
    }

    private func configureLayout() {
        reasonBadge.addSubview(reasonLabel)
        contentView.addSubview(foodImageView)
        contentView.addSubview(reasonBadge)
        contentView.addSubview(favoriteButton)
        contentView.addSubview(nameLabel)
        contentView.addSubview(ratingLabel)
        contentView.addSubview(priceLabel)
        contentView.addSubview(addButton)

        NSLayoutConstraint.activate([
            foodImageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            foodImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            foodImageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            foodImageView.heightAnchor.constraint(equalToConstant: 110),

            favoriteButton.topAnchor.constraint(equalTo: foodImageView.topAnchor, constant: 8),
            favoriteButton.trailingAnchor.constraint(equalTo: foodImageView.trailingAnchor, constant: -8),
            favoriteButton.widthAnchor.constraint(equalToConstant: 28),
            favoriteButton.heightAnchor.constraint(equalToConstant: 28),

            reasonBadge.topAnchor.constraint(equalTo: foodImageView.topAnchor, constant: 8),
            reasonBadge.leadingAnchor.constraint(equalTo: foodImageView.leadingAnchor, constant: 8),
            reasonBadge.trailingAnchor.constraint(lessThanOrEqualTo: favoriteButton.leadingAnchor, constant: -6),
            reasonLabel.topAnchor.constraint(equalTo: reasonBadge.topAnchor, constant: 3),
            reasonLabel.bottomAnchor.constraint(equalTo: reasonBadge.bottomAnchor, constant: -3),
            reasonLabel.leadingAnchor.constraint(equalTo: reasonBadge.leadingAnchor, constant: 7),
            reasonLabel.trailingAnchor.constraint(equalTo: reasonBadge.trailingAnchor, constant: -7),

            nameLabel.topAnchor.constraint(equalTo: foodImageView.bottomAnchor, constant: 6),
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),

            ratingLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 2),
            ratingLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            ratingLabel.trailingAnchor.constraint(lessThanOrEqualTo: contentView.trailingAnchor, constant: -4),

            priceLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            priceLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            priceLabel.topAnchor.constraint(greaterThanOrEqualTo: ratingLabel.bottomAnchor, constant: 2),
            priceLabel.trailingAnchor.constraint(lessThanOrEqualTo: addButton.leadingAnchor, constant: -6),

            addButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -2),
            addButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -2),
            addButton.widthAnchor.constraint(equalToConstant: 28),
            addButton.heightAnchor.constraint(equalToConstant: 28)
        ])
    }

    private func updateFavoriteImage() {
        let symbol = isFavorited ? "heart.fill" : "heart"
        favoriteButton.setImage(
            UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 14)),
            for: .normal
        )
    }

    @objc private func favoriteTapped() {
        // Мгновенно перекрашиваем сердечко; карточка остаётся на месте.
        isFavorited.toggle()
        updateFavoriteImage()
        onFavoriteTap?()
    }

    @objc private func addTapped() {
        onAddTap?()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        foodImageView.image = nil
        nameLabel.text = nil
        ratingLabel.text = nil
        priceLabel.text = nil
        reasonLabel.text = nil
        reasonBadge.isHidden = true
        onFavoriteTap = nil
        onAddTap = nil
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
