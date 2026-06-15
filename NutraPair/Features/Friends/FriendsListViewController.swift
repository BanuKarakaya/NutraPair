import UIKit

final class FriendsListViewController: UIViewController {
    private let viewModel = FriendsListViewModel()

    private let scrollView = UIScrollView()
    private let scrollContent = UIView()
    private let gradientView = GradientHeaderView()

    private let eyebrowLabel: UILabel = {
        let label = UILabel()
        label.text = "FRIENDS"
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.accentDeep
        return label
    }()
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Stay in sync"
        label.font = Theme.Font.display()
        label.textColor = Theme.textPrimary
        label.numberOfLines = 2
        return label
    }()

    private let codeCard: FriendCodeCard = FriendCodeCard()
    private let addButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = Theme.accent
        config.baseForegroundColor = .white
        var attr = AttributedString("Add a friend")
        attr.font = Theme.Font.bodyEmphasis()
        config.attributedTitle = attr
        config.image = UIImage(systemName: "plus",
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .bold))
        config.imagePadding = 6
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20)
        let button = UIButton(configuration: config)
        return button
    }()

    private let incomingHeader = FriendsListViewController.makeSectionHeader("INCOMING REQUESTS")
    private let incomingStack = UIStackView()
    private let friendsHeader  = FriendsListViewController.makeSectionHeader("FRIENDS")
    private let friendsStack   = UIStackView()
    private let outgoingHeader = FriendsListViewController.makeSectionHeader("SENT REQUESTS")
    private let outgoingStack  = UIStackView()

    private let emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "No friends yet — share your code or add someone else's to get started."
        label.font = Theme.Font.body()
        label.textColor = Theme.textSecondary
        label.numberOfLines = 0
        label.textAlignment = .center
        return label
    }()

    private let refreshControl = UIRefreshControl()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        navigationController?.setNavigationBarHidden(true, animated: false)
        setupLayout()
        wireActions()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        updateCodeCard()
        viewModel.load()
    }

    // MARK: - Layout

    private func setupLayout() {
        // Header content inside the gradient.
        let titleStack = UIStackView(arrangedSubviews: [eyebrowLabel, titleLabel])
        titleStack.axis = .vertical
        titleStack.spacing = 4
        titleStack.alignment = .leading
        gradientView.contentStack.addArrangedSubview(titleStack)
        let spacer = UIView()
        spacer.heightAnchor.constraint(equalToConstant: 8).isActive = true
        gradientView.contentStack.addArrangedSubview(spacer)

        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.refreshControl = refreshControl
        refreshControl.tintColor = Theme.accent
        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)

        [scrollView, scrollContent, gradientView, codeCard, addButton,
         incomingHeader, incomingStack, friendsHeader, friendsStack,
         outgoingHeader, outgoingStack, emptyLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }

        view.addSubview(scrollView)
        scrollView.addSubview(scrollContent)
        scrollContent.addSubview(gradientView)
        scrollContent.addSubview(codeCard)
        scrollContent.addSubview(addButton)
        scrollContent.addSubview(incomingHeader)
        scrollContent.addSubview(incomingStack)
        scrollContent.addSubview(friendsHeader)
        scrollContent.addSubview(friendsStack)
        scrollContent.addSubview(outgoingHeader)
        scrollContent.addSubview(outgoingStack)
        scrollContent.addSubview(emptyLabel)

        [incomingStack, friendsStack, outgoingStack].forEach {
            $0.axis = .vertical
            $0.spacing = 10
        }

        NSLayoutConstraint.activate([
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

            codeCard.topAnchor.constraint(equalTo: gradientView.bottomAnchor, constant: -40),
            codeCard.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            codeCard.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            addButton.topAnchor.constraint(equalTo: codeCard.bottomAnchor, constant: Theme.Spacing.m),
            addButton.centerXAnchor.constraint(equalTo: scrollContent.centerXAnchor),
            addButton.heightAnchor.constraint(equalToConstant: 48),

            incomingHeader.topAnchor.constraint(equalTo: addButton.bottomAnchor, constant: Theme.Spacing.l),
            incomingHeader.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.l),
            incomingStack.topAnchor.constraint(equalTo: incomingHeader.bottomAnchor, constant: Theme.Spacing.s),
            incomingStack.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            incomingStack.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            friendsHeader.topAnchor.constraint(equalTo: incomingStack.bottomAnchor, constant: Theme.Spacing.l),
            friendsHeader.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.l),
            friendsStack.topAnchor.constraint(equalTo: friendsHeader.bottomAnchor, constant: Theme.Spacing.s),
            friendsStack.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            friendsStack.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            outgoingHeader.topAnchor.constraint(equalTo: friendsStack.bottomAnchor, constant: Theme.Spacing.l),
            outgoingHeader.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.l),
            outgoingStack.topAnchor.constraint(equalTo: outgoingHeader.bottomAnchor, constant: Theme.Spacing.s),
            outgoingStack.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            outgoingStack.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),
            outgoingStack.bottomAnchor.constraint(lessThanOrEqualTo: scrollContent.bottomAnchor, constant: -Theme.Spacing.xl),

            emptyLabel.topAnchor.constraint(equalTo: addButton.bottomAnchor, constant: Theme.Spacing.xl),
            emptyLabel.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.l),
            emptyLabel.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.l)
        ])
    }

    private static func makeSectionHeader(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.textSecondary
        return label
    }

    // MARK: - Actions

    private func wireActions() {
        addButton.addTarget(self, action: #selector(addFriendTapped), for: .touchUpInside)
        codeCard.onCopyTapped = { [weak self] in self?.copyOwnCode() }
    }

    private func bindViewModel() {
        viewModel.onChange = { [weak self] in self?.render() }
        viewModel.onError = { [weak self] error in
            self?.refreshControl.endRefreshing()
            self?.presentAlert(title: "Error", message: error.localizedDescription)
        }
        viewModel.onSendResult = { [weak self] result in
            switch result {
            case .sent:           self?.presentAlert(title: "Request sent ✓", message: nil)
            case .alreadyFriends: self?.presentAlert(title: "Already friends", message: nil)
            case .alreadyPending: self?.presentAlert(title: "Request already pending", message: nil)
            case .selfCode:       self?.presentAlert(title: "That's your own code", message: nil)
            case .notFound:       self?.presentAlert(title: "No one has that code", message: nil)
            }
        }
    }

    @objc private func handleRefresh() {
        viewModel.load()
    }

    @objc private func addFriendTapped() {
        let alert = UIAlertController(title: "Add a friend",
                                       message: "Enter your friend's code.",
                                       preferredStyle: .alert)
        alert.addTextField { field in
            field.placeholder = "XXXX-XXXX"
            field.autocapitalizationType = .allCharacters
            field.autocorrectionType = .no
            field.font = .monospacedSystemFont(ofSize: 17, weight: .semibold)
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Send", style: .default) { [weak self, weak alert] _ in
            let code = alert?.textFields?.first?.text ?? ""
            guard !code.trimmingCharacters(in: .whitespaces).isEmpty else { return }
            self?.viewModel.sendRequest(code: code)
        })
        present(alert, animated: true)
    }

    private func copyOwnCode() {
        guard let code = ProfileService.shared.cachedProfile?.friendCode else { return }
        UIPasteboard.general.string = code
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func updateCodeCard() {
        let code = ProfileService.shared.cachedProfile?.friendCode ?? "—"
        codeCard.configure(code: code)
    }

    private func presentAlert(title: String, message: String?) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Render

    private func render() {
        refreshControl.endRefreshing()
        updateCodeCard()

        let snap = viewModel.snapshot
        let hasAnything = !snap.friends.isEmpty || !snap.incoming.isEmpty || !snap.outgoing.isEmpty
        emptyLabel.isHidden = hasAnything

        rebuild(incomingStack, header: incomingHeader, items: snap.incoming) { req in
            let row = FriendRequestRow()
            row.configure(profile: req.profile, direction: .incoming)
            row.onAccept = { [weak self] in self?.viewModel.accept(req.profile.id) }
            row.onDecline = { [weak self] in self?.viewModel.remove(req.profile.id) }
            return row
        }

        rebuild(friendsStack, header: friendsHeader, items: snap.friends) { summary in
            let row = FriendSummaryRow()
            row.configure(summary: summary)
            row.onTap = { [weak self] in self?.openDetail(profile: summary.profile) }
            row.onUnfriend = { [weak self] in
                self?.confirmUnfriend(name: summary.profile.displayName) {
                    self?.viewModel.remove(summary.profile.id)
                }
            }
            return row
        }

        rebuild(outgoingStack, header: outgoingHeader, items: snap.outgoing) { req in
            let row = FriendRequestRow()
            row.configure(profile: req.profile, direction: .outgoing)
            row.onCancel = { [weak self] in self?.viewModel.remove(req.profile.id) }
            return row
        }
    }

    private func rebuild<Item>(_ stack: UIStackView,
                                header: UILabel,
                                items: [Item],
                                make: (Item) -> UIView) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let visible = !items.isEmpty
        header.isHidden = !visible
        stack.isHidden = !visible
        for item in items {
            stack.addArrangedSubview(make(item))
        }
    }

    private func openDetail(profile: Profile) {
        let detail = FriendDetailViewController(profile: profile)
        navigationController?.pushViewController(detail, animated: true)
    }

    private func confirmUnfriend(name: String, action: @escaping () -> Void) {
        let alert = UIAlertController(
            title: "Unfriend \(name)?",
            message: "They will no longer see your habits, and you will no longer see theirs.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Unfriend", style: .destructive) { _ in action() })
        present(alert, animated: true)
    }
}

// MARK: - FriendCodeCard

private final class FriendCodeCard: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "YOUR CODE"
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.accentDeep
        return label
    }()
    private let codeLabel: UILabel = {
        let label = UILabel()
        label.font = .monospacedSystemFont(ofSize: 30, weight: .bold)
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
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold))
        config.imagePadding = 4
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
        return UIButton(configuration: config)
    }()
    var onCopyTapped: (() -> Void)?

    init() {
        super.init(frame: .zero)
        applyCardStyle()

        let row = UIStackView(arrangedSubviews: [codeLabel, UIView(), copyButton])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = Theme.Spacing.m

        let stack = UIStackView(arrangedSubviews: [titleLabel, row])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: Theme.Spacing.m),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Theme.Spacing.m),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.m),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.m)
        ])

        copyButton.addAction(UIAction { [weak self] _ in self?.onCopyTapped?() }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(code: String) { codeLabel.text = code }
}

// MARK: - Friend rows

private final class FriendSummaryRow: UIControl {
    private let avatar = AvatarCircleView()
    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.cardTitle()
        label.textColor = Theme.textPrimary
        return label
    }()
    private let progressLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.cardSubtitle()
        label.textColor = Theme.textSecondary
        return label
    }()
    private let chevron: UIImageView = {
        let iv = UIImageView(image: UIImage(systemName: "chevron.right",
                                            withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .bold)))
        iv.tintColor = Theme.textTertiary
        return iv
    }()

    var onTap: (() -> Void)?
    var onUnfriend: (() -> Void)?

    init() {
        super.init(frame: .zero)
        applyCardStyle()

        let text = UIStackView(arrangedSubviews: [nameLabel, progressLabel])
        text.axis = .vertical
        text.spacing = 2
        text.alignment = .leading

        let row = UIStackView(arrangedSubviews: [avatar, text, chevron])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = Theme.Spacing.m
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.m),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.m)
        ])

        addTarget(self, action: #selector(tapped), for: .touchUpInside)
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(longPressed(_:)))
        addGestureRecognizer(longPress)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(summary: FriendSummary) {
        avatar.configure(initial: String(summary.profile.displayName.prefix(1)).uppercased())
        nameLabel.text = summary.profile.displayName
        if summary.totalToday == 0 {
            progressLabel.text = "No tasks today"
        } else {
            progressLabel.text = "\(summary.completedToday) of \(summary.totalToday) today"
        }
    }

    @objc private func tapped() { onTap?() }

    @objc private func longPressed(_ recognizer: UILongPressGestureRecognizer) {
        guard recognizer.state == .began else { return }
        onUnfriend?()
    }
}

private final class FriendRequestRow: UIView {
    enum Direction { case incoming, outgoing }

    private let avatar = AvatarCircleView()
    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.cardTitle()
        label.textColor = Theme.textPrimary
        return label
    }()
    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.cardSubtitle()
        label.textColor = Theme.textSecondary
        return label
    }()
    private let primaryButton = FriendRequestRow.makePill(title: "Accept", style: .accent)
    private let secondaryButton = FriendRequestRow.makePill(title: "Decline", style: .ghost)

    var onAccept: (() -> Void)?
    var onDecline: (() -> Void)?
    var onCancel: (() -> Void)?

    init() {
        super.init(frame: .zero)
        applyCardStyle()

        let text = UIStackView(arrangedSubviews: [nameLabel, subtitleLabel])
        text.axis = .vertical
        text.spacing = 2
        text.alignment = .leading

        let buttonRow = UIStackView(arrangedSubviews: [secondaryButton, primaryButton])
        buttonRow.axis = .horizontal
        buttonRow.spacing = 8

        let topRow = UIStackView(arrangedSubviews: [avatar, text])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = Theme.Spacing.m

        let stack = UIStackView(arrangedSubviews: [topRow, buttonRow])
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.m),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.m)
        ])

        primaryButton.addAction(UIAction { [weak self] _ in self?.primaryTapped() }, for: .touchUpInside)
        secondaryButton.addAction(UIAction { [weak self] _ in self?.secondaryTapped() }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(profile: Profile, direction: Direction) {
        avatar.configure(initial: String(profile.displayName.prefix(1)).uppercased())
        nameLabel.text = profile.displayName
        switch direction {
        case .incoming:
            subtitleLabel.text = "Wants to be friends"
            setTitle(primaryButton, "Accept", style: .accent)
            setTitle(secondaryButton, "Decline", style: .ghost)
            secondaryButton.isHidden = false
        case .outgoing:
            subtitleLabel.text = "Awaiting their reply"
            setTitle(primaryButton, "Cancel request", style: .ghost)
            secondaryButton.isHidden = true
        }
    }

    private func primaryTapped() {
        if !secondaryButton.isHidden { onAccept?() } else { onCancel?() }
    }
    private func secondaryTapped() { onDecline?() }

    private enum PillStyle { case accent, ghost }
    private static func makePill(title: String, style: PillStyle) -> UIButton {
        var config = UIButton.Configuration.filled()
        switch style {
        case .accent:
            config.baseBackgroundColor = Theme.accent
            config.baseForegroundColor = .white
        case .ghost:
            config.baseBackgroundColor = UIColor(white: 0.93, alpha: 1)
            config.baseForegroundColor = Theme.textPrimary
        }
        var attr = AttributedString(title)
        attr.font = Theme.Font.bodyEmphasis()
        config.attributedTitle = attr
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16)
        let button = UIButton(configuration: config)
        return button
    }

    private func setTitle(_ button: UIButton, _ title: String, style: PillStyle) {
        var config = button.configuration
        switch style {
        case .accent:
            config?.baseBackgroundColor = Theme.accent
            config?.baseForegroundColor = .white
        case .ghost:
            config?.baseBackgroundColor = UIColor(white: 0.93, alpha: 1)
            config?.baseForegroundColor = Theme.textPrimary
        }
        var attr = AttributedString(title)
        attr.font = Theme.Font.bodyEmphasis()
        config?.attributedTitle = attr
        button.configuration = config
    }
}

private final class AvatarCircleView: UIView {
    private let label: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.rounded(size: 18, weight: .bold)
        label.textColor = .white
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    init() {
        super.init(frame: .zero)
        backgroundColor = Theme.accent
        layer.cornerRadius = 22
        layer.masksToBounds = true
        translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 44),
            heightAnchor.constraint(equalToConstant: 44),
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(initial: String) {
        label.text = initial.isEmpty ? "?" : initial
    }
}
