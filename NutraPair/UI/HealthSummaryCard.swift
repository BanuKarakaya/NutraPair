import UIKit

final class HealthSummaryCard: UIView {

    private let stepsRow = MetricRow(
        icon: "figure.walk",
        iconTint: Theme.accent,
        iconBackground: Theme.accent.withAlphaComponent(0.12),
        title: "STEPS",
        unit: ""
    )
    private let energyRow = MetricRow(
        icon: "flame.fill",
        iconTint: Theme.flame,
        iconBackground: Theme.flame.withAlphaComponent(0.12),
        title: "ACTIVE ENERGY",
        unit: "kcal"
    )
    private let waterRow = MetricRow(
        icon: "drop.fill",
        iconTint: UIColor(red: 0.30, green: 0.62, blue: 0.95, alpha: 1.0),
        iconBackground: UIColor(red: 0.30, green: 0.62, blue: 0.95, alpha: 0.12),
        title: "WATER",
        unit: "L"
    )

    private let stack = UIStackView()
    private let emptyView = HealthEmptyView()

    var onConnect: (() -> Void)?
    var isAvailable: Bool = true

    init() {
        super.init(frame: .zero)
        applyCardStyle()
        setupLayout()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func setupLayout() {
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.l
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(stepsRow)
        stack.addArrangedSubview(energyRow)
        stack.addArrangedSubview(waterRow)

        emptyView.translatesAutoresizingMaskIntoConstraints = false
        emptyView.onConnect = { [weak self] in self?.onConnect?() }

        addSubview(stack)
        addSubview(emptyView)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: Theme.Spacing.m + 2),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -(Theme.Spacing.m + 2)),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.m),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.m),

            emptyView.topAnchor.constraint(equalTo: topAnchor, constant: Theme.Spacing.l),
            emptyView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Theme.Spacing.l),
            emptyView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.m),
            emptyView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.m)
        ])

        emptyView.isHidden = true
    }

    /// Pass `nil` to show the "Connect Apple Health" state.
    func configure(snapshot: HealthSnapshot?) {
        if !HealthKitService.isAvailable {
            stack.isHidden = true
            emptyView.isHidden = false
            emptyView.configure(message: "Health is not available on this device.", showButton: false)
            return
        }

        guard let snapshot else {
            stack.isHidden = true
            emptyView.isHidden = false
            emptyView.configure(message: "Connect Apple Health to see today's activity.", showButton: true)
            return
        }

        stack.isHidden = false
        emptyView.isHidden = true

        stepsRow.configure(value: snapshot.steps, goal: snapshot.goalSteps,
                            valueFormatter: { Self.integerString($0) },
                            goalFormatter:  { Self.integerString($0) })
        energyRow.configure(value: snapshot.activeEnergy, goal: snapshot.goalEnergy,
                            valueFormatter: { Self.integerString($0) },
                            goalFormatter:  { Self.integerString($0) })
        waterRow.configure(value: snapshot.water, goal: snapshot.goalWater,
                            valueFormatter: { String(format: "%.1f", $0) },
                            goalFormatter:  { String(format: "%.1f", $0) })
    }

    private static func integerString(_ d: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: d)) ?? "0"
    }
}

private final class MetricRow: UIView {
    private let iconBackground = UIView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let valueLabel = UILabel()
    private let trackView = UIView()
    private let fillView = UIView()
    private var fillWidth: NSLayoutConstraint!

    private let unit: String

    init(icon: String, iconTint: UIColor, iconBackground bg: UIColor, title: String, unit: String) {
        self.unit = unit
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        iconBackground.backgroundColor = bg
        iconBackground.layer.cornerRadius = Theme.Radius.tile
        iconBackground.layer.cornerCurve = .continuous
        iconBackground.translatesAutoresizingMaskIntoConstraints = false

        iconView.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold))
        iconView.tintColor = iconTint
        iconView.contentMode = .center
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconBackground.addSubview(iconView)

        titleLabel.text = title
        titleLabel.font = Theme.Font.eyebrow()
        titleLabel.textColor = Theme.textSecondary

        valueLabel.font = Theme.Font.rounded(size: 20, weight: .bold)
        valueLabel.textColor = Theme.textPrimary
        valueLabel.textAlignment = .right
        valueLabel.setContentHuggingPriority(.required, for: .horizontal)

        trackView.backgroundColor = UIColor(white: 0.94, alpha: 1.0)
        trackView.layer.cornerRadius = 5
        trackView.translatesAutoresizingMaskIntoConstraints = false

        fillView.backgroundColor = iconTint
        fillView.layer.cornerRadius = 5
        fillView.translatesAutoresizingMaskIntoConstraints = false
        trackView.addSubview(fillView)
        fillWidth = fillView.widthAnchor.constraint(equalTo: trackView.widthAnchor, multiplier: 0)

        let headerRow = UIStackView(arrangedSubviews: [iconBackground, titleLabel, valueLabel])
        headerRow.axis = .horizontal
        headerRow.alignment = .center
        headerRow.spacing = Theme.Spacing.m
        headerRow.translatesAutoresizingMaskIntoConstraints = false

        let columnStack = UIStackView(arrangedSubviews: [headerRow, trackView])
        columnStack.axis = .vertical
        columnStack.spacing = 8
        columnStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(columnStack)

        NSLayoutConstraint.activate([
            iconBackground.widthAnchor.constraint(equalToConstant: 36),
            iconBackground.heightAnchor.constraint(equalToConstant: 36),
            iconView.centerXAnchor.constraint(equalTo: iconBackground.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBackground.centerYAnchor),

            trackView.heightAnchor.constraint(equalToConstant: 10),
            fillView.leadingAnchor.constraint(equalTo: trackView.leadingAnchor),
            fillView.topAnchor.constraint(equalTo: trackView.topAnchor),
            fillView.bottomAnchor.constraint(equalTo: trackView.bottomAnchor),
            fillWidth,

            columnStack.topAnchor.constraint(equalTo: topAnchor),
            columnStack.bottomAnchor.constraint(equalTo: bottomAnchor),
            columnStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            columnStack.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(value: Double,
                   goal: Double,
                   valueFormatter: (Double) -> String,
                   goalFormatter: (Double) -> String) {
        let unitSuffix = unit.isEmpty ? "" : " \(unit)"
        valueLabel.text = "\(valueFormatter(value)) / \(goalFormatter(goal))\(unitSuffix)"
        let ratio = goal > 0 ? min(1.0, value / goal) : 0
        fillWidth.isActive = false
        fillWidth = fillView.widthAnchor.constraint(equalTo: trackView.widthAnchor, multiplier: CGFloat(ratio))
        fillWidth.isActive = true
        UIView.animate(withDuration: 0.35, delay: 0,
                       usingSpringWithDamping: 0.85, initialSpringVelocity: 0.5,
                       options: [.allowUserInteraction]) {
            self.superview?.layoutIfNeeded()
        }
    }
}

private final class HealthEmptyView: UIView {
    var onConnect: (() -> Void)?

    private let messageLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.body()
        label.textColor = Theme.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    private let connectButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.baseForegroundColor = Theme.accent
        config.baseBackgroundColor = Theme.accent
        var attr = AttributedString("Connect Apple Health")
        attr.font = Theme.Font.bodyEmphasis()
        config.attributedTitle = attr
        config.image = UIImage(systemName: "heart.fill",
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold))
        config.imagePadding = 6
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 18, bottom: 10, trailing: 18)
        return UIButton(configuration: config)
    }()

    init() {
        super.init(frame: .zero)
        let stack = UIStackView(arrangedSubviews: [messageLabel, connectButton])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = Theme.Spacing.m
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
        connectButton.addAction(UIAction { [weak self] _ in self?.onConnect?() }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(message: String, showButton: Bool) {
        messageLabel.text = message
        connectButton.isHidden = !showButton
    }
}
