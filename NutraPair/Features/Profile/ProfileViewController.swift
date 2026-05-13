import UIKit

final class ProfileViewController: UIViewController {
    private let viewModel = ProfileViewModel()

    private let scrollView = UIScrollView()
    private let scrollContent = UIView()
    private let gradientView = GradientHeaderView()

    private let avatarBackground: UIView = {
        let view = UIView()
        view.backgroundColor = .white
        view.layer.cornerRadius = 50
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOpacity = 0.10
        view.layer.shadowRadius = 16
        view.layer.shadowOffset = CGSize(width: 0, height: 6)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let avatarLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.rounded(size: 40, weight: .heavy)
        label.textColor = Theme.accent
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.title()
        label.textColor = Theme.textPrimary
        label.textAlignment = .center
        return label
    }()

    private let streakInfoLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.body()
        label.textColor = Theme.textSecondary
        return label
    }()
    private let dotSeparatorLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.body()
        label.textColor = Theme.textTertiary
        label.text = "·"
        return label
    }()
    private let friendsInfoLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.body()
        label.textColor = Theme.textSecondary
        label.isUserInteractionEnabled = true
        return label
    }()
    private lazy var subtitleStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [streakInfoLabel, dotSeparatorLabel, friendsInfoLabel])
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .center
        return stack
    }()

    private let friendCodeRow = FriendCodeRowView()
    private let streakCard = StatCardView(icon: "flame.fill", iconColor: Theme.flame, title: "Current streak", suffix: "days")
    private let completionsCard = StatCardView(icon: "checkmark.circle.fill", iconColor: Theme.accent, title: "Total completions", suffix: "checks")

    private let heatmapHeader: UILabel = {
        let label = UILabel()
        label.text = "LAST 90 DAYS"
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.textSecondary
        return label
    }()
    private let heatmapCard: UIView = {
        let v = UIView()
        v.applyCardStyle()
        return v
    }()
    private let heatmapView = StreakHeatmapView()

    private let activityHeader: UILabel = {
        let label = UILabel()
        label.text = "TODAY'S ACTIVITY"
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.textSecondary
        return label
    }()
    private let healthCard = HealthSummaryCard()

    private let signOutButton: UIButton = {
        var config = UIButton.Configuration.plain()
        var attrTitle = AttributedString("Sign out")
        attrTitle.font = Theme.Font.bodyEmphasis()
        config.attributedTitle = attrTitle
        config.baseForegroundColor = Theme.destructive
        config.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 28, bottom: 14, trailing: 28)
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        navigationController?.setNavigationBarHidden(true, animated: false)
        setupLayout()
        bindViewModel()
        signOutButton.addTarget(self, action: #selector(signOutTapped), for: .touchUpInside)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        viewModel.load()
    }

    private func setupLayout() {
        avatarBackground.addSubview(avatarLabel)

        let tapFriends = UITapGestureRecognizer(target: self, action: #selector(openFriendsTab))
        friendsInfoLabel.addGestureRecognizer(tapFriends)

        let headerStack = UIStackView(arrangedSubviews: [avatarBackground, nameLabel, subtitleStack])
        headerStack.axis = .vertical
        headerStack.alignment = .center
        headerStack.spacing = Theme.Spacing.s
        headerStack.setCustomSpacing(Theme.Spacing.m, after: avatarBackground)
        gradientView.contentStack.addArrangedSubview(headerStack)

        let bottomSpacer = UIView()
        bottomSpacer.heightAnchor.constraint(equalToConstant: 30).isActive = true
        gradientView.contentStack.addArrangedSubview(bottomSpacer)

        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollContent.translatesAutoresizingMaskIntoConstraints = false
        gradientView.translatesAutoresizingMaskIntoConstraints = false
        streakCard.translatesAutoresizingMaskIntoConstraints = false
        completionsCard.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)
        scrollView.addSubview(scrollContent)
        scrollContent.addSubview(gradientView)
        scrollContent.addSubview(friendCodeRow)
        scrollContent.addSubview(streakCard)
        scrollContent.addSubview(completionsCard)
        scrollContent.addSubview(heatmapHeader)
        scrollContent.addSubview(heatmapCard)
        scrollContent.addSubview(activityHeader)
        scrollContent.addSubview(healthCard)
        scrollContent.addSubview(signOutButton)
        friendCodeRow.translatesAutoresizingMaskIntoConstraints = false
        friendCodeRow.onCopy = { [weak self] in self?.copyFriendCode() }

        heatmapHeader.translatesAutoresizingMaskIntoConstraints = false
        heatmapCard.translatesAutoresizingMaskIntoConstraints = false
        heatmapView.translatesAutoresizingMaskIntoConstraints = false
        heatmapCard.addSubview(heatmapView)

        activityHeader.translatesAutoresizingMaskIntoConstraints = false
        healthCard.translatesAutoresizingMaskIntoConstraints = false
        healthCard.onConnect = { [weak self] in self?.viewModel.connectHealth() }

        NSLayoutConstraint.activate([
            avatarBackground.widthAnchor.constraint(equalToConstant: 100),
            avatarBackground.heightAnchor.constraint(equalToConstant: 100),
            avatarLabel.centerXAnchor.constraint(equalTo: avatarBackground.centerXAnchor),
            avatarLabel.centerYAnchor.constraint(equalTo: avatarBackground.centerYAnchor),

            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            scrollContent.topAnchor.constraint(equalTo: scrollView.topAnchor),
            scrollContent.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            scrollContent.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            scrollContent.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            scrollContent.widthAnchor.constraint(equalTo: scrollView.widthAnchor),

            gradientView.topAnchor.constraint(equalTo: scrollContent.topAnchor),
            gradientView.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor),
            gradientView.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor),

            friendCodeRow.topAnchor.constraint(equalTo: gradientView.bottomAnchor, constant: Theme.Spacing.l),
            friendCodeRow.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            friendCodeRow.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            streakCard.topAnchor.constraint(equalTo: friendCodeRow.bottomAnchor, constant: Theme.Spacing.m),
            streakCard.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            streakCard.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            completionsCard.topAnchor.constraint(equalTo: streakCard.bottomAnchor, constant: Theme.Spacing.m),
            completionsCard.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            completionsCard.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            heatmapHeader.topAnchor.constraint(equalTo: completionsCard.bottomAnchor, constant: Theme.Spacing.l),
            heatmapHeader.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.l),

            heatmapCard.topAnchor.constraint(equalTo: heatmapHeader.bottomAnchor, constant: Theme.Spacing.s),
            heatmapCard.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            heatmapCard.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            heatmapView.topAnchor.constraint(equalTo: heatmapCard.topAnchor, constant: Theme.Spacing.m),
            heatmapView.bottomAnchor.constraint(equalTo: heatmapCard.bottomAnchor, constant: -Theme.Spacing.m),
            heatmapView.leadingAnchor.constraint(equalTo: heatmapCard.leadingAnchor, constant: Theme.Spacing.m),
            heatmapView.trailingAnchor.constraint(equalTo: heatmapCard.trailingAnchor, constant: -Theme.Spacing.m),

            activityHeader.topAnchor.constraint(equalTo: heatmapCard.bottomAnchor, constant: Theme.Spacing.l),
            activityHeader.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.l),

            healthCard.topAnchor.constraint(equalTo: activityHeader.bottomAnchor, constant: Theme.Spacing.s),
            healthCard.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            healthCard.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            signOutButton.topAnchor.constraint(equalTo: healthCard.bottomAnchor, constant: Theme.Spacing.xl),
            signOutButton.centerXAnchor.constraint(equalTo: scrollContent.centerXAnchor),
            signOutButton.bottomAnchor.constraint(lessThanOrEqualTo: scrollContent.bottomAnchor, constant: -Theme.Spacing.l)
        ])
    }

    private func bindViewModel() {
        viewModel.onChange = { [weak self] in self?.render() }
        viewModel.onError = { [weak self] error in
            let alert = UIAlertController(title: "Error",
                                          message: error.localizedDescription,
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self?.present(alert, animated: true)
        }
    }

    private func render() {
        let profile = viewModel.profile
        nameLabel.text = profile?.displayName ?? "—"
        let initial = profile?.displayName.first.map { String($0).uppercased() } ?? "?"
        avatarLabel.text = initial
        let streak = profile?.currentStreak ?? 0
        let friends = viewModel.friendCount
        streakInfoLabel.text = "🔥 \(streak) day streak"
        friendsInfoLabel.text = "👥 \(friends) friend\(friends == 1 ? "" : "s")"
        friendCodeRow.configure(code: profile?.friendCode ?? "—")
        streakCard.setValue(streak)
        completionsCard.setValue(profile?.totalCompletions ?? 0)
        heatmapView.configure(history: viewModel.history)
        healthCard.configure(snapshot: viewModel.health)
    }

    private func copyFriendCode() {
        guard let code = viewModel.profile?.friendCode else { return }
        UIPasteboard.general.string = code
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    @objc private func openFriendsTab() {
        // Friends tab is index 2 (Today, Tasks, Friends, Profile).
        UISelectionFeedbackGenerator().selectionChanged()
        tabBarController?.selectedIndex = 2
    }

    @objc private func signOutTapped() {
        let alert = UIAlertController(title: "Sign out?", message: nil, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Sign out", style: .destructive) { [weak self] _ in
            self?.viewModel.signOut()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
}

private final class FriendCodeRowView: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "YOUR FRIEND CODE"
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.textSecondary
        return label
    }()
    private let codeLabel: UILabel = {
        let label = UILabel()
        label.font = .monospacedSystemFont(ofSize: 22, weight: .bold)
        label.textColor = Theme.textPrimary
        return label
    }()
    private let copyButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.baseForegroundColor = Theme.accent
        config.baseBackgroundColor = Theme.accent
        var attr = AttributedString("Copy")
        attr.font = Theme.Font.bodyEmphasis()
        config.attributedTitle = attr
        config.image = UIImage(systemName: "doc.on.doc.fill",
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold))
        config.imagePadding = 4
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
        return UIButton(configuration: config)
    }()

    var onCopy: (() -> Void)?

    init() {
        super.init(frame: .zero)
        applyCardStyle()

        let textStack = UIStackView(arrangedSubviews: [titleLabel, codeLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .leading

        let row = UIStackView(arrangedSubviews: [textStack, UIView(), copyButton])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = Theme.Spacing.m
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.m),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.m)
        ])

        copyButton.addAction(UIAction { [weak self] _ in self?.onCopy?() }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(code: String) { codeLabel.text = code }
}

private final class StatCardView: UIView {
    private let iconBackground: UIView = {
        let view = UIView()
        view.layer.cornerRadius = Theme.Radius.tile
        view.layer.cornerCurve = .continuous
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    private let iconImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()
    private let titleLabel = UILabel()
    private let valueLabel = UILabel()
    private let suffixLabel = UILabel()

    init(icon: String, iconColor: UIColor, title: String, suffix: String) {
        super.init(frame: .zero)
        applyCardStyle()

        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .semibold)
        iconImageView.image = UIImage(systemName: icon, withConfiguration: config)
        iconImageView.tintColor = iconColor
        iconBackground.backgroundColor = iconColor.withAlphaComponent(0.12)
        iconBackground.addSubview(iconImageView)

        titleLabel.text = title.uppercased()
        titleLabel.font = Theme.Font.eyebrow()
        titleLabel.textColor = Theme.textSecondary

        valueLabel.font = Theme.Font.numberLarge()
        valueLabel.textColor = Theme.textPrimary

        suffixLabel.text = suffix
        suffixLabel.font = Theme.Font.body()
        suffixLabel.textColor = Theme.textSecondary

        let valueRow = UIStackView(arrangedSubviews: [valueLabel, suffixLabel])
        valueRow.axis = .horizontal
        valueRow.alignment = .lastBaseline
        valueRow.spacing = 6

        let textStack = UIStackView(arrangedSubviews: [titleLabel, valueRow])
        textStack.axis = .vertical
        textStack.spacing = 4

        let row = UIStackView(arrangedSubviews: [iconBackground, textStack])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = Theme.Spacing.m
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        NSLayoutConstraint.activate([
            iconBackground.widthAnchor.constraint(equalToConstant: 48),
            iconBackground.heightAnchor.constraint(equalToConstant: 48),
            iconImageView.centerXAnchor.constraint(equalTo: iconBackground.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: iconBackground.centerYAnchor),

            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.m),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.m),
            row.topAnchor.constraint(equalTo: topAnchor, constant: Theme.Spacing.m),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Theme.Spacing.m)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setValue(_ value: Int) { valueLabel.text = "\(value)" }
}
