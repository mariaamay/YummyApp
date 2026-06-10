import UIKit

/// Карточка рекомендованного блюда в горизонтальной карусели.
final class RecommendationCardCell: UICollectionViewCell {

    static let reuseID = "RecommendationCardCell"

    /// Колбэк нажатия на сердечко (лайк/анлайк).
    var onFavoriteTap: (() -> Void)?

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
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let priceLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var favoriteButton: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .systemRed
        button.backgroundColor = .systemBackground.withAlphaComponent(0.85)
        button.layer.cornerRadius = 14
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(favoriteTapped), for: .touchUpInside)
        return button
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with item: FoodItem, isFavorite: Bool) {
        nameLabel.text = item.name
        priceLabel.text = String(format: "$%.2f", item.price)
        foodImageView.setRemoteImage(item.img)
        let symbol = isFavorite ? "heart.fill" : "heart"
        favoriteButton.setImage(UIImage(systemName: symbol), for: .normal)
    }

    private func configureLayout() {
        let textStack = UIStackView(arrangedSubviews: [nameLabel, priceLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(foodImageView)
        contentView.addSubview(textStack)
        contentView.addSubview(favoriteButton)

        NSLayoutConstraint.activate([
            foodImageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            foodImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            foodImageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            foodImageView.heightAnchor.constraint(equalToConstant: 110),

            favoriteButton.topAnchor.constraint(equalTo: foodImageView.topAnchor, constant: 8),
            favoriteButton.trailingAnchor.constraint(equalTo: foodImageView.trailingAnchor, constant: -8),
            favoriteButton.widthAnchor.constraint(equalToConstant: 28),
            favoriteButton.heightAnchor.constraint(equalToConstant: 28),

            textStack.topAnchor.constraint(equalTo: foodImageView.bottomAnchor, constant: 8),
            textStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            textStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            textStack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor)
        ])
    }

    @objc private func favoriteTapped() {
        onFavoriteTap?()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        foodImageView.image = nil
        nameLabel.text = nil
        priceLabel.text = nil
        onFavoriteTap = nil
    }
}
