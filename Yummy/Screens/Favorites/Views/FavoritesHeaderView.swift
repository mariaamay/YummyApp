import UIKit

/// Глобальная шапка экрана Favorites: заголовок «❤️ Favorites» с подзаголовком,
/// аватар профиля с бейджем очков и сегмент-контрол (For You / Liked / …).
final class FavoritesHeaderView: UICollectionReusableView {

    static let reuseID = "FavoritesHeaderView"

    var onProfileTap: (() -> Void)?
    var onSelectTab: ((FavoritesTabFilter) -> Void)?

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.attributedText = NSAttributedString(string: "♥️ ")
        label.font = .systemFont(ofSize: 34, weight: .bold)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var avatarButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(
            UIImage(systemName: "person.crop.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 54)),
            for: .normal
        )
        button.tintColor = .systemPink
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(profileTapped), for: .touchUpInside)
        return button
    }()

    private let pointsBadge: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 12, weight: .bold)
        label.textColor = .white
        label.textAlignment = .center
        label.backgroundColor = .systemPink
        label.layer.cornerRadius = 11
        label.layer.masksToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let segmentContainer: UIView = {
        let view = UIView()
        view.backgroundColor = .secondarySystemBackground
        view.layer.cornerRadius = 18
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let segmentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private var tabButtons: [UIButton] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(selectedTab: FavoritesTabFilter, points: Int) {
        subtitleLabel.text = String(localized: "Your personal food space") + " ✨"
        // «♥️ Favorites» — эмодзи + крупный заголовок.
        let title = NSMutableAttributedString(string: "❤️ ", attributes: [
            .font: UIFont.systemFont(ofSize: 30)
        ])
        title.append(NSAttributedString(string: String(localized: "Favorites"), attributes: [
            .font: UIFont.systemFont(ofSize: 34, weight: .bold),
            .foregroundColor: UIColor.label
        ]))
        titleLabel.attributedText = title
        pointsBadge.text = "  ★ \(points)  "
        updateAvatar()
        updateSelection(selectedTab)
    }

    /// Показывает фото профиля (из `@AppStorage("profilePhoto")`), иначе — SF-символ.
    private func updateAvatar() {
        if let data = UserDefaults.standard.data(forKey: "profilePhoto"),
           let image = UIImage(data: data) {
            avatarButton.setImage(image.withRenderingMode(.alwaysOriginal), for: .normal)
            avatarButton.imageView?.contentMode = .scaleAspectFill
            avatarButton.contentHorizontalAlignment = .fill
            avatarButton.contentVerticalAlignment = .fill
            avatarButton.layer.cornerRadius = 30
            avatarButton.clipsToBounds = true
        } else {
            avatarButton.setImage(
                UIImage(systemName: "person.crop.circle.fill",
                        withConfiguration: UIImage.SymbolConfiguration(pointSize: 54)),
                for: .normal
            )
            avatarButton.imageView?.contentMode = .center
            avatarButton.layer.cornerRadius = 0
            avatarButton.clipsToBounds = false
        }
    }

    private func configureLayout() {
        addSubview(titleLabel)
        addSubview(subtitleLabel)
        addSubview(avatarButton)
        addSubview(pointsBadge)
        addSubview(segmentContainer)
        segmentContainer.addSubview(segmentStack)

        for tab in FavoritesTabFilter.allCases {
            segmentStack.addArrangedSubview(makeTabButton(for: tab))
        }

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: avatarButton.leadingAnchor, constant: -8),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            subtitleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),

            avatarButton.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            avatarButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            avatarButton.widthAnchor.constraint(equalToConstant: 60),
            avatarButton.heightAnchor.constraint(equalToConstant: 60),

            pointsBadge.topAnchor.constraint(equalTo: avatarButton.bottomAnchor, constant: -8),
            pointsBadge.centerXAnchor.constraint(equalTo: avatarButton.centerXAnchor),
            pointsBadge.heightAnchor.constraint(equalToConstant: 22),

            segmentContainer.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 18),
            segmentContainer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            segmentContainer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            segmentContainer.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            segmentContainer.heightAnchor.constraint(equalToConstant: 72),

            segmentStack.topAnchor.constraint(equalTo: segmentContainer.topAnchor, constant: 8),
            segmentStack.bottomAnchor.constraint(equalTo: segmentContainer.bottomAnchor, constant: -8),
            segmentStack.leadingAnchor.constraint(equalTo: segmentContainer.leadingAnchor, constant: 6),
            segmentStack.trailingAnchor.constraint(equalTo: segmentContainer.trailingAnchor, constant: -6)
        ])
    }

    private func makeTabButton(for tab: FavoritesTabFilter) -> UIButton {
        let button = UIButton(type: .system)
        button.tag = tab.rawValue
        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: tab.iconName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 17))
        config.title = tab.title
        config.titleAlignment = .center
        config.imagePlacement = .top
        config.imagePadding = 5
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 2, bottom: 6, trailing: 2)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var out = incoming
            out.font = .systemFont(ofSize: 12, weight: .semibold)
            return out
        }
        button.configuration = config
        button.addTarget(self, action: #selector(tabTapped(_:)), for: .touchUpInside)
        tabButtons.append(button)
        return button
    }

    private func updateSelection(_ tab: FavoritesTabFilter) {
        for button in tabButtons {
            let isSelected = button.tag == tab.rawValue
            button.configuration?.baseForegroundColor = isSelected ? .systemPink : .secondaryLabel
            button.configuration?.background.backgroundColor = isSelected
                ? UIColor.systemPink.withAlphaComponent(0.12) : .clear
            button.configuration?.background.cornerRadius = 14
        }
    }

    @objc private func profileTapped() { onProfileTap?() }

    @objc private func tabTapped(_ sender: UIButton) {
        guard let tab = FavoritesTabFilter(rawValue: sender.tag) else { return }
        updateSelection(tab)
        onSelectTab?(tab)
    }
}
