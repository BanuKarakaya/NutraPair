import UIKit

final class TodayViewController: UIViewController {
    private let viewModel = TodayViewModel()

    private let scrollView = UIScrollView()
    private let scrollContent = UIView()
    private let gradientView = GradientHeaderView()

    private let eyebrowLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.accentDeep
        return label
    }()
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.display()
        label.textColor = Theme.textPrimary
        label.numberOfLines = 2
        label.lineBreakMode = .byWordWrapping
        return label
    }()
    private let avatarBadge: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.rounded(size: 16, weight: .bold)
        label.textColor = .white
        label.textAlignment = .center
        label.backgroundColor = Theme.accent
        label.layer.cornerRadius = 18
        label.layer.masksToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let streakCard = StreakHeaderView()

    private let sectionLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.textSecondary
        return label
    }()
    private let sectionCountLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.textTertiary
        return label
    }()

    private let cardsStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        return stack
    }()

    private let emptyContainer: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.isHidden = true
        return view
    }()

    private let refreshControl = UIRefreshControl()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        navigationController?.setNavigationBarHidden(true, animated: false)
        setupLayout()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        updateHeaderText()
        viewModel.refresh()
    }

    private func setupLayout() {
        // Header content inside gradient
        let titleStack = UIStackView(arrangedSubviews: [eyebrowLabel, titleLabel])
        titleStack.axis = .vertical
        titleStack.spacing = 4
        titleStack.alignment = .leading

        let headerRow = UIStackView(arrangedSubviews: [titleStack, avatarBadge])
        headerRow.axis = .horizontal
        headerRow.alignment = .center
        gradientView.contentStack.addArrangedSubview(headerRow)
        // Add bottom padding inside the gradient so the overlapping card has visual space.
        let spacer = UIView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.heightAnchor.constraint(equalToConstant: 56).isActive = true
        gradientView.contentStack.addArrangedSubview(spacer)

        // Empty state — styled as a card so the screen never feels barren.
        emptyContainer.applyCardStyle()

        let iconCircle = UIView()
        iconCircle.backgroundColor = Theme.accent.withAlphaComponent(0.12)
        iconCircle.layer.cornerRadius = 32
        iconCircle.translatesAutoresizingMaskIntoConstraints = false

        let emptyIcon = UIImageView(image: UIImage(
            systemName: "sparkles",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 28, weight: .semibold)
        ))
        emptyIcon.tintColor = Theme.accent
        emptyIcon.contentMode = .center
        emptyIcon.translatesAutoresizingMaskIntoConstraints = false
        iconCircle.addSubview(emptyIcon)

        let emptyTitle = UILabel()
        emptyTitle.text = "Start your first routine"
        emptyTitle.font = Theme.Font.title()
        emptyTitle.textColor = Theme.textPrimary
        emptyTitle.textAlignment = .center
        emptyTitle.numberOfLines = 0

        let emptyBody = UILabel()
        emptyBody.text = "Pick a habit you'd like to do regularly —\nlike a morning walk or drinking water."
        emptyBody.font = Theme.Font.body()
        emptyBody.textColor = Theme.textSecondary
        emptyBody.textAlignment = .center
        emptyBody.numberOfLines = 0

        var buttonConfig = UIButton.Configuration.filled()
        buttonConfig.baseBackgroundColor = Theme.accent
        buttonConfig.baseForegroundColor = .white
        var attr = AttributedString("Add a habit")
        attr.font = Theme.Font.bodyEmphasis()
        buttonConfig.attributedTitle = attr
        buttonConfig.image = UIImage(systemName: "plus", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .bold))
        buttonConfig.imagePadding = 6
        buttonConfig.cornerStyle = .capsule
        buttonConfig.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 24, bottom: 12, trailing: 24)
        let emptyButton = UIButton(configuration: buttonConfig)
        emptyButton.addTarget(self, action: #selector(addHabitTapped), for: .touchUpInside)

        let emptyStack = UIStackView(arrangedSubviews: [iconCircle, emptyTitle, emptyBody, emptyButton])
        emptyStack.axis = .vertical
        emptyStack.alignment = .center
        emptyStack.spacing = 10
        emptyStack.setCustomSpacing(Theme.Spacing.m, after: iconCircle)
        emptyStack.setCustomSpacing(Theme.Spacing.l, after: emptyBody)
        emptyStack.translatesAutoresizingMaskIntoConstraints = false
        emptyContainer.addSubview(emptyStack)
        NSLayoutConstraint.activate([
            iconCircle.widthAnchor.constraint(equalToConstant: 64),
            iconCircle.heightAnchor.constraint(equalToConstant: 64),
            emptyIcon.centerXAnchor.constraint(equalTo: iconCircle.centerXAnchor),
            emptyIcon.centerYAnchor.constraint(equalTo: iconCircle.centerYAnchor),

            emptyStack.topAnchor.constraint(equalTo: emptyContainer.topAnchor, constant: Theme.Spacing.xl),
            emptyStack.bottomAnchor.constraint(equalTo: emptyContainer.bottomAnchor, constant: -Theme.Spacing.xl),
            emptyStack.leadingAnchor.constraint(equalTo: emptyContainer.leadingAnchor, constant: Theme.Spacing.l),
            emptyStack.trailingAnchor.constraint(equalTo: emptyContainer.trailingAnchor, constant: -Theme.Spacing.l)
        ])

        // Scroll setup
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.refreshControl = refreshControl
        refreshControl.tintColor = Theme.accent
        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollContent.translatesAutoresizingMaskIntoConstraints = false
        gradientView.translatesAutoresizingMaskIntoConstraints = false
        streakCard.translatesAutoresizingMaskIntoConstraints = false
        cardsStack.translatesAutoresizingMaskIntoConstraints = false
        sectionLabel.translatesAutoresizingMaskIntoConstraints = false
        sectionCountLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)
        scrollView.addSubview(scrollContent)
        scrollContent.addSubview(gradientView)
        scrollContent.addSubview(streakCard)
        scrollContent.addSubview(sectionLabel)
        scrollContent.addSubview(sectionCountLabel)
        scrollContent.addSubview(cardsStack)
        scrollContent.addSubview(emptyContainer)

        avatarBadge.widthAnchor.constraint(equalToConstant: 36).isActive = true
        avatarBadge.heightAnchor.constraint(equalToConstant: 36).isActive = true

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

            // Overlap the gradient bottom by 60pt for the hero card effect.
            streakCard.topAnchor.constraint(equalTo: gradientView.bottomAnchor, constant: -60),
            streakCard.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            streakCard.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            sectionLabel.topAnchor.constraint(equalTo: streakCard.bottomAnchor, constant: Theme.Spacing.l),
            sectionLabel.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.l),
            sectionCountLabel.centerYAnchor.constraint(equalTo: sectionLabel.centerYAnchor),
            sectionCountLabel.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.l),

            cardsStack.topAnchor.constraint(equalTo: sectionLabel.bottomAnchor, constant: Theme.Spacing.s),
            cardsStack.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            cardsStack.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),
            cardsStack.bottomAnchor.constraint(lessThanOrEqualTo: scrollContent.bottomAnchor, constant: -Theme.Spacing.xl),

            emptyContainer.topAnchor.constraint(equalTo: sectionLabel.bottomAnchor, constant: Theme.Spacing.m),
            emptyContainer.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            emptyContainer.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),
            emptyContainer.bottomAnchor.constraint(lessThanOrEqualTo: scrollContent.bottomAnchor, constant: -Theme.Spacing.xl)
        ])

        sectionLabel.text = "TODAY'S TASKS"
    }

    private func updateHeaderText() {
        let date = Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        eyebrowLabel.text = formatter.string(from: date).uppercased()

        let hour = Calendar.current.component(.hour, from: date)
        let greeting: String
        switch hour {
        case 5..<12:  greeting = "Good morning"
        case 12..<17: greeting = "Good afternoon"
        case 17..<22: greeting = "Good evening"
        default:      greeting = "Hello"
        }
        let name = ProfileService.shared.cachedProfile?.displayName.components(separatedBy: " ").first ?? ""
        titleLabel.text = name.isEmpty ? greeting : "\(greeting), \(name)"

        let initial = ProfileService.shared.cachedProfile?.displayName.first.map { String($0).uppercased() } ?? "?"
        avatarBadge.text = initial
    }

    private func bindViewModel() {
        viewModel.onChange = { [weak self] in self?.render() }
        viewModel.onError = { [weak self] error in
            self?.refreshControl.endRefreshing()
            self?.presentError(error)
        }
    }

    @objc private func handleRefresh() { viewModel.refresh() }

    @objc private func addHabitTapped() {
        guard let tabBar = tabBarController,
              let viewControllers = tabBar.viewControllers,
              viewControllers.count > 1,
              let tasksNav = viewControllers[1] as? UINavigationController else { return }
        // Switch to the Habits tab and open the new-habit editor.
        tabBar.selectedIndex = 1
        tasksNav.popToRootViewController(animated: false)
        tasksNav.pushViewController(TaskEditorViewController(editing: nil), animated: true)
    }

    private func render() {
        refreshControl.endRefreshing()
        updateHeaderText()

        let streak = viewModel.profile?.currentStreak ?? 0
        let total = viewModel.todaysTasks.count
        let done  = viewModel.todaysTasks.filter { viewModel.completedTaskIds.contains($0.id) }.count
        streakCard.configure(streak: streak, completedToday: done, totalToday: total)

        sectionCountLabel.text = total == 0 ? "" : "\(done)/\(total)"

        cardsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let isEmpty = viewModel.todaysTasks.isEmpty
        emptyContainer.isHidden = !isEmpty
        // Hide the "TODAY'S TASKS" section header in the empty state — the empty card has its own title.
        sectionLabel.isHidden = isEmpty
        sectionCountLabel.isHidden = isEmpty

        for task in viewModel.todaysTasks {
            let card = TaskCardView()
            let isDone = viewModel.completedTaskIds.contains(task.id)
            card.configure(emoji: task.emoji, name: task.name, subtitle: nil, isCompleted: isDone)
            card.onToggle = { [weak self, weak card] in
                guard let self else { return }
                let next = !(card?.isCompleted ?? false)
                card?.setCompleted(next, animated: true)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                self.viewModel.toggle(taskId: task.id)
            }
            cardsStack.addArrangedSubview(card)
        }
    }

    private func presentError(_ error: Error) {
        let alert = UIAlertController(title: "Something went wrong",
                                      message: error.localizedDescription,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
