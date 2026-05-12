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

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.body()
        label.textColor = Theme.textSecondary
        label.textAlignment = .center
        return label
    }()

    private let streakCard = StatCardView(icon: "flame.fill", iconColor: Theme.flame, title: "Current streak", suffix: "days")
    private let completionsCard = StatCardView(icon: "checkmark.circle.fill", iconColor: Theme.accent, title: "Total completions", suffix: "checks")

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

        let headerStack = UIStackView(arrangedSubviews: [avatarBackground, nameLabel, subtitleLabel])
        headerStack.axis = .vertical
        headerStack.alignment = .center
        headerStack.spacing = Theme.Spacing.s
        headerStack.setCustomSpacing(Theme.Spacing.m, after: avatarBackground)
        gradientView.contentStack.addArrangedSubview(headerStack)

        let bottomSpacer = UIView()
        bottomSpacer.heightAnchor.constraint(equalToConstant: 30).isActive = true
        gradientView.contentStack.addArrangedSubview(bottomSpacer)

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollContent.translatesAutoresizingMaskIntoConstraints = false
        gradientView.translatesAutoresizingMaskIntoConstraints = false
        streakCard.translatesAutoresizingMaskIntoConstraints = false
        completionsCard.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)
        scrollView.addSubview(scrollContent)
        scrollContent.addSubview(gradientView)
        scrollContent.addSubview(streakCard)
        scrollContent.addSubview(completionsCard)
        scrollContent.addSubview(signOutButton)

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

            streakCard.topAnchor.constraint(equalTo: gradientView.bottomAnchor, constant: Theme.Spacing.l),
            streakCard.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            streakCard.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            completionsCard.topAnchor.constraint(equalTo: streakCard.bottomAnchor, constant: Theme.Spacing.m),
            completionsCard.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            completionsCard.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            signOutButton.topAnchor.constraint(equalTo: completionsCard.bottomAnchor, constant: Theme.Spacing.xl),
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
        subtitleLabel.text = streak == 0 ? "Keep going — your streak starts today." :
            (streak == 1 ? "1 day streak 🔥" : "\(streak) day streak 🔥")
        streakCard.setValue(streak)
        completionsCard.setValue(profile?.totalCompletions ?? 0)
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
