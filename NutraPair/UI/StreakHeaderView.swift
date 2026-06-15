import UIKit

/// Hero card showing the current streak + today's progress.
final class StreakHeaderView: UIView {

    private let eyebrowLabel: UILabel = {
        let label = UILabel()
        label.text = "CURRENT STREAK"
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.accent
        label.setContentHuggingPriority(.required, for: .horizontal)
        return label
    }()

    private let flameImageView: UIImageView = {
        let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .bold)
        let image = UIImage(systemName: "flame.fill", withConfiguration: config)
        let iv = UIImageView(image: image)
        iv.tintColor = Theme.flame
        iv.contentMode = .scaleAspectFit
        return iv
    }()

    private let numberLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.hero()
        label.textColor = Theme.textPrimary
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7
        return label
    }()

    private let unitLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.rounded(size: 18, weight: .semibold)
        label.textColor = Theme.textSecondary
        return label
    }()

    private let progressLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.cardSubtitle()
        label.textColor = Theme.textSecondary
        return label
    }()

    private let progressBackground: UIView = {
        let view = UIView()
        view.backgroundColor = Theme.background
        view.layer.cornerRadius = 5
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    private let progressFill: UIView = {
        let view = UIView()
        view.backgroundColor = Theme.accent
        view.layer.cornerRadius = 5
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    private var progressFillWidth: NSLayoutConstraint!

    init() {
        super.init(frame: .zero)
        applyCardStyle()
        setupLayout()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func setupLayout() {
        let eyebrowRow = UIStackView(arrangedSubviews: [eyebrowLabel, flameImageView, UIView()])
        eyebrowRow.axis = .horizontal
        eyebrowRow.spacing = 6
        eyebrowRow.alignment = .center

        let numberRow = UIStackView(arrangedSubviews: [numberLabel, unitLabel])
        numberRow.axis = .horizontal
        numberRow.spacing = 6
        numberRow.alignment = .lastBaseline

        progressBackground.addSubview(progressFill)
        progressFillWidth = progressFill.widthAnchor.constraint(equalTo: progressBackground.widthAnchor, multiplier: 0)
        NSLayoutConstraint.activate([
            progressFill.leadingAnchor.constraint(equalTo: progressBackground.leadingAnchor),
            progressFill.topAnchor.constraint(equalTo: progressBackground.topAnchor),
            progressFill.bottomAnchor.constraint(equalTo: progressBackground.bottomAnchor),
            progressFillWidth,
            progressBackground.heightAnchor.constraint(equalToConstant: 10)
        ])

        let stack = UIStackView(arrangedSubviews: [eyebrowRow, numberRow, progressLabel, progressBackground])
        stack.axis = .vertical
        stack.spacing = 8
        stack.setCustomSpacing(2, after: eyebrowRow)
        stack.setCustomSpacing(14, after: numberRow)
        stack.setCustomSpacing(6, after: progressLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 22),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -22)
        ])
    }

    func configure(streak: Int, completedToday: Int, totalToday: Int) {
        numberLabel.text = "\(streak)"
        unitLabel.text = streak == 1 ? "day" : "days"

        if totalToday == 0 {
            progressLabel.text = "No tasks scheduled today — enjoy your rest."
            updateProgress(ratio: 0)
        } else if completedToday >= totalToday {
            progressLabel.text = "All \(totalToday) tasks complete today 🎉"
            updateProgress(ratio: 1)
        } else {
            progressLabel.text = "\(completedToday) of \(totalToday) complete today"
            updateProgress(ratio: CGFloat(completedToday) / CGFloat(totalToday))
        }
    }

    private func updateProgress(ratio: CGFloat) {
        let clamped = max(0, min(1, ratio))
        progressFillWidth.isActive = false
        progressFillWidth = progressFill.widthAnchor.constraint(equalTo: progressBackground.widthAnchor, multiplier: clamped)
        progressFillWidth.isActive = true
        UIView.animate(withDuration: 0.4, delay: 0,
                       usingSpringWithDamping: 0.85, initialSpringVelocity: 0.5,
                       options: [.allowUserInteraction]) {
            self.layoutIfNeeded()
        }
    }
}
