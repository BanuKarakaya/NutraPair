import UIKit

final class TaskCardView: UIView {
    private let emojiTile: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    private let emojiLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 24)
        label.textAlignment = .center
        return label
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.cardTitle()
        label.textColor = Theme.textPrimary
        label.numberOfLines = 2
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.cardSubtitle()
        label.textColor = Theme.textSecondary
        label.numberOfLines = 1
        return label
    }()

    private let checkboxButton: UIButton = {
        let button = UIButton(type: .system)
        button.setContentHuggingPriority(.required, for: .horizontal)
        return button
    }()

    var onToggle: (() -> Void)?
    private(set) var isCompleted: Bool = false
    private var currentTitle: String = ""

    init() {
        super.init(frame: .zero)
        applyCardStyle()

        emojiTile.layer.cornerRadius = Theme.Radius.tile
        emojiTile.layer.cornerCurve = .continuous
        emojiLabel.translatesAutoresizingMaskIntoConstraints = false
        emojiTile.addSubview(emojiLabel)

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .leading

        let row = UIStackView(arrangedSubviews: [emojiTile, textStack, checkboxButton])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = Theme.Spacing.m
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        NSLayoutConstraint.activate([
            emojiTile.widthAnchor.constraint(equalToConstant: 48),
            emojiTile.heightAnchor.constraint(equalToConstant: 48),
            emojiLabel.centerXAnchor.constraint(equalTo: emojiTile.centerXAnchor),
            emojiLabel.centerYAnchor.constraint(equalTo: emojiTile.centerYAnchor),

            checkboxButton.widthAnchor.constraint(equalToConstant: 32),
            checkboxButton.heightAnchor.constraint(equalToConstant: 32),

            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.m),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.m),
            row.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14)
        ])

        checkboxButton.addTarget(self, action: #selector(checkboxTapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(emoji: String?, name: String, subtitle: String?, isCompleted: Bool) {
        let safeEmoji = (emoji?.isEmpty ?? true) ? "✨" : (emoji ?? "✨")
        emojiLabel.text = safeEmoji
        emojiTile.backgroundColor = safeEmoji.deterministicTileColor
        currentTitle = name
        subtitleLabel.text = subtitle
        subtitleLabel.isHidden = (subtitle?.isEmpty ?? true)
        setCompleted(isCompleted, animated: false)
    }

    func setCompleted(_ completed: Bool, animated: Bool) {
        isCompleted = completed
        let symbolName = completed ? "checkmark.circle.fill" : "circle"
        let config = UIImage.SymbolConfiguration(pointSize: 30, weight: .regular)
        let image = UIImage(systemName: symbolName, withConfiguration: config)
        checkboxButton.setImage(image, for: .normal)
        checkboxButton.tintColor = completed ? Theme.accent : Theme.textTertiary

        // Strikethrough title when complete.
        let attributes: [NSAttributedString.Key: Any] = [
            .font: Theme.Font.cardTitle(),
            .foregroundColor: completed ? Theme.textTertiary : Theme.textPrimary,
            .strikethroughStyle: completed ? NSUnderlineStyle.single.rawValue : 0
        ]
        titleLabel.attributedText = NSAttributedString(string: currentTitle, attributes: attributes)

        if animated {
            checkboxButton.transform = CGAffineTransform(scaleX: 0.65, y: 0.65)
            UIView.animate(withDuration: 0.32,
                           delay: 0,
                           usingSpringWithDamping: 0.55,
                           initialSpringVelocity: 0.9,
                           options: [],
                           animations: { self.checkboxButton.transform = .identity },
                           completion: nil)
        }
    }

    @objc private func checkboxTapped() {
        onToggle?()
    }
}
