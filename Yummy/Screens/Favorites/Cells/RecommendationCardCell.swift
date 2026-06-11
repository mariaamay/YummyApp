import UIKit

/// Карточка блюда в горизонтальной карусели (избранное / рекомендации).
/// Картинка, плашка причины с иконкой, сердечко, название/ресторан/время+рейтинг,
/// цена и контрол количества (плюс + выезжающий минус) с тёмным оверлеем-счётчиком.
final class RecommendationCardCell: UICollectionViewCell {

    static let reuseID = "RecommendationCardCell"

    /// Колбэк нажатия на сердечко (лайк/анлайк).
    var onFavoriteTap: (() -> Void)?
    /// Колбэк «+» — добавить в заказ.
    var onAddTap: (() -> Void)?
    /// Колбэк «−» — убрать одну единицу из заказа.
    var onRemoveTap: (() -> Void)?

    private var isFavorited = false

    private let foodImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = 14
        iv.backgroundColor = .secondarySystemBackground
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    /// Полупрозрачный чёрный слой поверх картинки со счётчиком добавленных в заказ.
    private let orderOverlay: UIView = {
        let view = UIView()
        view.backgroundColor = .black.withAlphaComponent(0.45)
        view.layer.cornerRadius = 14
        view.alpha = 0
        view.isHidden = true
        view.isUserInteractionEnabled = false
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let orderCountLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 34, weight: .heavy)
        label.textColor = .white
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline).withWeight(.bold)
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let brandLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption1)
        label.textColor = .secondaryLabel
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let metaLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption2)
        label.textColor = .secondaryLabel
        label.numberOfLines = 1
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

    // MARK: Reason badge (icon + text)

    private let reasonBadge: UIView = {
        let view = UIView()
        view.backgroundColor = .systemPink
        view.layer.cornerRadius = 10
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let reasonIcon: UIImageView = {
        let iv = UIImageView()
        iv.tintColor = .white
        iv.contentMode = .scaleAspectFit
        iv.setContentHuggingPriority(.required, for: .horizontal)
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let reasonLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 10, weight: .semibold)
        label.textColor = .white
        label.numberOfLines = 2
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        label.lineBreakMode = .byTruncatingTail
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    // MARK: Buttons

    private lazy var favoriteButton: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .systemRed
        button.backgroundColor = .systemBackground.withAlphaComponent(0.9)
        button.layer.cornerRadius = 14
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(favoriteTapped), for: .touchUpInside)
        return button
    }()

    private lazy var addButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "plus", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)), for: .normal)
        button.tintColor = .systemPink
        button.backgroundColor = .systemPink.withAlphaComponent(0.18)
        button.layer.cornerRadius = 14
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(addTapped), for: .touchUpInside)
        return button
    }()

    /// Минус выезжает слева от плюса, когда блюдо уже в корзине.
    private lazy var minusButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "minus", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)), for: .normal)
        button.tintColor = .systemPink
        button.backgroundColor = .systemPink.withAlphaComponent(0.18)
        button.layer.cornerRadius = 14
        button.alpha = 0
        button.isHidden = true
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(removeTapped), for: .touchUpInside)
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
    func configure(with item: FoodItem, isFavorite: Bool, reason: RecommendationReason? = nil, orderCount: Int = 0) {
        nameLabel.text = item.name
        brandLabel.text = item.restaurantName
        metaLabel.text = "\(item.deliveryEstimate)  •  ★ \(item.rate)"
        priceLabel.text = String(format: "$%.2f", item.price)
        foodImageView.setRemoteImage(item.img)
        isFavorited = isFavorite
        updateFavoriteImage()
        setOrderCount(orderCount, animated: false)

        if let reason {
            reasonLabel.text = reason.text
            reasonIcon.image = UIImage(systemName: reason.iconName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 9, weight: .bold))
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
        case .lunch: base = .systemPurple
        case .dinner: base = .systemIndigo
        }
        return base.withAlphaComponent(0.9)
    }

    private func configureLayout() {
        let reasonStack = UIStackView(arrangedSubviews: [reasonIcon, reasonLabel])
        reasonStack.axis = .horizontal
        reasonStack.spacing = 4
        reasonStack.alignment = .center
        reasonStack.translatesAutoresizingMaskIntoConstraints = false
        reasonBadge.addSubview(reasonStack)

        orderOverlay.addSubview(orderCountLabel)
        contentView.addSubview(foodImageView)
        contentView.addSubview(orderOverlay)
        contentView.addSubview(reasonBadge)
        contentView.addSubview(favoriteButton)
        contentView.addSubview(nameLabel)
        contentView.addSubview(brandLabel)
        contentView.addSubview(metaLabel)
        contentView.addSubview(priceLabel)
        contentView.addSubview(addButton)
        contentView.addSubview(minusButton)

        NSLayoutConstraint.activate([
            foodImageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            foodImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            foodImageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            foodImageView.heightAnchor.constraint(equalToConstant: 120),

            orderOverlay.topAnchor.constraint(equalTo: foodImageView.topAnchor),
            orderOverlay.leadingAnchor.constraint(equalTo: foodImageView.leadingAnchor),
            orderOverlay.trailingAnchor.constraint(equalTo: foodImageView.trailingAnchor),
            orderOverlay.bottomAnchor.constraint(equalTo: foodImageView.bottomAnchor),
            orderCountLabel.centerXAnchor.constraint(equalTo: orderOverlay.centerXAnchor),
            orderCountLabel.centerYAnchor.constraint(equalTo: orderOverlay.centerYAnchor),

            favoriteButton.topAnchor.constraint(equalTo: foodImageView.topAnchor, constant: 8),
            favoriteButton.trailingAnchor.constraint(equalTo: foodImageView.trailingAnchor, constant: -8),
            favoriteButton.widthAnchor.constraint(equalToConstant: 28),
            favoriteButton.heightAnchor.constraint(equalToConstant: 28),

            reasonBadge.topAnchor.constraint(equalTo: foodImageView.topAnchor, constant: 8),
            reasonBadge.leadingAnchor.constraint(equalTo: foodImageView.leadingAnchor, constant: 8),
            reasonBadge.trailingAnchor.constraint(lessThanOrEqualTo: favoriteButton.leadingAnchor, constant: -6),
            reasonStack.topAnchor.constraint(equalTo: reasonBadge.topAnchor, constant: 4),
            reasonStack.bottomAnchor.constraint(equalTo: reasonBadge.bottomAnchor, constant: -4),
            reasonStack.leadingAnchor.constraint(equalTo: reasonBadge.leadingAnchor, constant: 7),
            reasonStack.trailingAnchor.constraint(equalTo: reasonBadge.trailingAnchor, constant: -7),

            nameLabel.topAnchor.constraint(equalTo: foodImageView.bottomAnchor, constant: 8),
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),

            brandLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 2),
            brandLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            brandLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),

            metaLabel.topAnchor.constraint(equalTo: brandLabel.bottomAnchor, constant: 2),
            metaLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            metaLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),

            priceLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            priceLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            priceLabel.topAnchor.constraint(greaterThanOrEqualTo: metaLabel.bottomAnchor, constant: 4),
            priceLabel.trailingAnchor.constraint(lessThanOrEqualTo: minusButton.leadingAnchor, constant: -6),

            addButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -2),
            addButton.centerYAnchor.constraint(equalTo: priceLabel.centerYAnchor),
            addButton.widthAnchor.constraint(equalToConstant: 28),
            addButton.heightAnchor.constraint(equalToConstant: 28),

            minusButton.trailingAnchor.constraint(equalTo: addButton.leadingAnchor, constant: -6),
            minusButton.centerYAnchor.constraint(equalTo: addButton.centerYAnchor),
            minusButton.widthAnchor.constraint(equalToConstant: 28),
            minusButton.heightAnchor.constraint(equalToConstant: 28)
        ])
    }

    /// Показывает/обновляет счётчик и контрол количества. Затемнение картинки и
    /// выезд «минуса» — плавно, с анимацией.
    func setOrderCount(_ count: Int, animated: Bool = true) {
        orderCountLabel.text = "\(count)"
        let show = count > 0

        let apply = {
            self.orderOverlay.alpha = show ? 1 : 0
            self.minusButton.alpha = show ? 1 : 0
            self.minusButton.transform = show ? .identity : CGAffineTransform(translationX: 34, y: 0)
        }

        guard animated else {
            apply()
            orderOverlay.isHidden = !show
            minusButton.isHidden = !show
            return
        }

        // Скрытые вью не анимируются — сначала показываем, потом плавно меняем альфу.
        orderOverlay.isHidden = false
        minusButton.isHidden = false
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseInOut], animations: apply) { _ in
            self.orderOverlay.isHidden = !show
            self.minusButton.isHidden = !show
        }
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

    @objc private func addTapped() { onAddTap?() }
    @objc private func removeTapped() { onRemoveTap?() }

    override func prepareForReuse() {
        super.prepareForReuse()
        foodImageView.image = nil
        nameLabel.text = nil
        brandLabel.text = nil
        metaLabel.text = nil
        priceLabel.text = nil
        reasonLabel.text = nil
        reasonIcon.image = nil
        reasonBadge.isHidden = true
        orderOverlay.isHidden = true
        orderOverlay.alpha = 0
        orderCountLabel.text = nil
        minusButton.isHidden = true
        minusButton.alpha = 0
        minusButton.transform = CGAffineTransform(translationX: 34, y: 0)
        onFavoriteTap = nil
        onAddTap = nil
        onRemoveTap = nil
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
