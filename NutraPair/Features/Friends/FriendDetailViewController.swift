import UIKit

final class FriendDetailViewController: UIViewController {
    private let viewModel: FriendDetailViewModel

    private let scrollView = UIScrollView()
    private let scrollContent = UIView()
    private let gradientView = GradientHeaderView()
    private let streakView = StreakHeaderView()

    private let eyebrowLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.accentDeep
        return label
    }()
    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.display()
        label.textColor = Theme.textPrimary
        label.numberOfLines = 2
        return label
    }()

    private let sectionLabel: UILabel = {
        let label = UILabel()
        label.text = "TODAY'S TASKS"
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.textSecondary
        return label
    }()
    private let cardsStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        return stack
    }()
    private let emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "No tasks scheduled today."
        label.font = Theme.Font.body()
        label.textColor = Theme.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    private let refreshControl = UIRefreshControl()

    init(profile: Profile) {
        self.viewModel = FriendDetailViewModel(userId: profile.id, prefetchedProfile: profile)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        navigationController?.setNavigationBarHidden(false, animated: false)
        navigationItem.largeTitleDisplayMode = .never
        title = viewModel.profile?.displayName

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "ellipsis.circle"),
            primaryAction: nil,
            menu: makeMenu()
        )

        setupLayout()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
        renderHeader()
        viewModel.refresh()
    }

    private func setupLayout() {
        let titleStack = UIStackView(arrangedSubviews: [eyebrowLabel, nameLabel])
        titleStack.axis = .vertical
        titleStack.spacing = 4
        titleStack.alignment = .leading
        gradientView.contentStack.addArrangedSubview(titleStack)
        let spacer = UIView()
        spacer.heightAnchor.constraint(equalToConstant: 56).isActive = true
        gradientView.contentStack.addArrangedSubview(spacer)

        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.refreshControl = refreshControl
        refreshControl.tintColor = Theme.accent
        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)

        [scrollView, scrollContent, gradientView, streakView, sectionLabel, cardsStack, emptyLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }

        view.addSubview(scrollView)
        scrollView.addSubview(scrollContent)
        scrollContent.addSubview(gradientView)
        scrollContent.addSubview(streakView)
        scrollContent.addSubview(sectionLabel)
        scrollContent.addSubview(cardsStack)
        scrollContent.addSubview(emptyLabel)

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

            streakView.topAnchor.constraint(equalTo: gradientView.bottomAnchor, constant: -60),
            streakView.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            streakView.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),

            sectionLabel.topAnchor.constraint(equalTo: streakView.bottomAnchor, constant: Theme.Spacing.l),
            sectionLabel.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.l),

            cardsStack.topAnchor.constraint(equalTo: sectionLabel.bottomAnchor, constant: Theme.Spacing.s),
            cardsStack.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.m),
            cardsStack.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.m),
            cardsStack.bottomAnchor.constraint(lessThanOrEqualTo: scrollContent.bottomAnchor, constant: -Theme.Spacing.xl),

            emptyLabel.topAnchor.constraint(equalTo: sectionLabel.bottomAnchor, constant: Theme.Spacing.l),
            emptyLabel.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: Theme.Spacing.l),
            emptyLabel.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -Theme.Spacing.l),
            emptyLabel.bottomAnchor.constraint(lessThanOrEqualTo: scrollContent.bottomAnchor, constant: -Theme.Spacing.xl)
        ])
    }

    private func makeMenu() -> UIMenu {
        let unfriend = UIAction(title: "Unfriend",
                                image: UIImage(systemName: "person.fill.xmark"),
                                attributes: .destructive) { [weak self] _ in
            self?.confirmUnfriend()
        }
        return UIMenu(children: [unfriend])
    }

    private func confirmUnfriend() {
        guard let name = viewModel.profile?.displayName else { return }
        let alert = UIAlertController(
            title: "Unfriend \(name)?",
            message: "They will no longer see your habits, and you will no longer see theirs.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Unfriend", style: .destructive) { [weak self] _ in
            self?.viewModel.unfriend()
        })
        present(alert, animated: true)
    }

    private func bindViewModel() {
        viewModel.onChange = { [weak self] in self?.render() }
        viewModel.onError = { [weak self] error in
            self?.refreshControl.endRefreshing()
            let alert = UIAlertController(title: "Couldn't load",
                                          message: error.localizedDescription,
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self?.present(alert, animated: true)
        }
        viewModel.onRemoved = { [weak self] in
            self?.navigationController?.popViewController(animated: true)
        }
    }

    @objc private func handleRefresh() {
        viewModel.refresh()
    }

    private func renderHeader() {
        let profile = viewModel.profile
        title = profile?.displayName
        nameLabel.text = profile?.displayName ?? "Friend"
        eyebrowLabel.text = "FRIEND"
    }

    private func render() {
        refreshControl.endRefreshing()
        renderHeader()

        let streak = viewModel.profile?.currentStreak ?? 0
        let total = viewModel.todaysTasks.count
        let done = viewModel.todaysTasks.filter { viewModel.completedTaskIds.contains($0.id) }.count
        streakView.configure(streak: streak, completedToday: done, totalToday: total)

        cardsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        emptyLabel.isHidden = !viewModel.todaysTasks.isEmpty

        for task in viewModel.todaysTasks {
            let card = TaskCardView()
            let isDone = viewModel.completedTaskIds.contains(task.id)
            card.configure(emoji: task.emoji, name: task.name, subtitle: nil, isCompleted: isDone)
            card.isUserInteractionEnabled = false // read-only
            cardsStack.addArrangedSubview(card)
        }
    }
}
