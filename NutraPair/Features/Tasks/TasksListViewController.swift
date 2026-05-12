import UIKit

final class TasksListViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let viewModel = TasksListViewModel()
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    private let emptyView = TasksEmptyView()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Tasks"
        view.backgroundColor = Theme.background

        // Large title styling
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.largeTitleDisplayMode = .always

        let largeTitleAppearance = UINavigationBarAppearance()
        largeTitleAppearance.configureWithTransparentBackground()
        largeTitleAppearance.backgroundColor = Theme.background
        largeTitleAppearance.largeTitleTextAttributes = [
            .font: Theme.Font.display(),
            .foregroundColor: Theme.textPrimary
        ]
        largeTitleAppearance.titleTextAttributes = [
            .font: Theme.Font.cardTitle(),
            .foregroundColor: Theme.textPrimary
        ]
        navigationController?.navigationBar.standardAppearance = largeTitleAppearance
        navigationController?.navigationBar.scrollEdgeAppearance = largeTitleAppearance
        navigationController?.navigationBar.tintColor = Theme.accent

        let addButton = UIBarButtonItem(
            image: UIImage(systemName: "plus.circle.fill",
                           withConfiguration: UIImage.SymbolConfiguration(pointSize: 26, weight: .semibold)),
            style: .plain, target: self, action: #selector(addTapped)
        )
        addButton.tintColor = Theme.accent
        navigationItem.rightBarButtonItem = addButton

        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = Theme.background
        tableView.separatorStyle = .singleLine
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 76, bottom: 0, right: 16)
        tableView.register(TaskRowCell.self, forCellReuseIdentifier: TaskRowCell.reuseID)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 64
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        emptyView.translatesAutoresizingMaskIntoConstraints = false
        emptyView.isHidden = true
        emptyView.onAddTapped = { [weak self] in self?.addTapped() }
        view.addSubview(emptyView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyView.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: Theme.Spacing.l),
            emptyView.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -Theme.Spacing.l)
        ])

        viewModel.onChange = { [weak self] in self?.render() }
        viewModel.onError = { [weak self] error in
            let alert = UIAlertController(title: "Error",
                                          message: error.localizedDescription,
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self?.present(alert, animated: true)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
        viewModel.load()
    }

    private func render() {
        tableView.reloadData()
        let isEmpty = viewModel.tasks.isEmpty
        emptyView.isHidden = !isEmpty
        tableView.isHidden = isEmpty
    }

    @objc private func addTapped() {
        let editor = TaskEditorViewController(editing: nil)
        navigationController?.pushViewController(editor, animated: true)
    }

    // MARK: - UITableView

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.tasks.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: TaskRowCell.reuseID, for: indexPath) as! TaskRowCell
        let task = viewModel.tasks[indexPath.row]
        cell.configure(emoji: task.emoji, name: task.name, weekdays: task.weekdays)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let task = viewModel.tasks[indexPath.row]
        let editor = TaskEditorViewController(editing: task)
        navigationController?.pushViewController(editor, animated: true)
    }

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let task = viewModel.tasks[indexPath.row]
        let archive = UIContextualAction(style: .destructive, title: "Archive") { [weak self] _, _, completion in
            self?.viewModel.archive(task)
            completion(true)
        }
        archive.backgroundColor = Theme.accent
        archive.image = UIImage(systemName: "archivebox.fill")
        return UISwipeActionsConfiguration(actions: [archive])
    }

    func tableView(_ tableView: UITableView,
                   contextMenuConfigurationForRowAt indexPath: IndexPath,
                   point: CGPoint) -> UIContextMenuConfiguration? {
        let task = viewModel.tasks[indexPath.row]
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in
            let delete = UIAction(title: "Delete permanently",
                                  image: UIImage(systemName: "trash"),
                                  attributes: .destructive) { [weak self] _ in
                self?.confirmDelete(task)
            }
            return UIMenu(title: "", children: [delete])
        }
    }

    private func confirmDelete(_ task: HabitTask) {
        let alert = UIAlertController(
            title: "Delete \(task.name)?",
            message: "All completion history for this task will be removed. This cannot be undone.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.viewModel.delete(task)
        })
        present(alert, animated: true)
    }
}

private final class TasksEmptyView: UIView {
    var onAddTapped: (() -> Void)?

    init() {
        super.init(frame: .zero)

        let icon = UIImageView(image: UIImage(
            systemName: "leaf.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 44, weight: .semibold)
        ))
        icon.tintColor = Theme.accent

        let title = UILabel()
        title.text = "Add your first habit"
        title.font = Theme.Font.title()
        title.textColor = Theme.textPrimary
        title.textAlignment = .center

        let body = UILabel()
        body.text = "Tap the + button to create something\nyou'd like to do every day."
        body.font = Theme.Font.body()
        body.textColor = Theme.textSecondary
        body.textAlignment = .center
        body.numberOfLines = 0

        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = Theme.accent
        config.baseForegroundColor = .white
        var attr = AttributedString("Add a habit")
        attr.font = Theme.Font.bodyEmphasis()
        config.attributedTitle = attr
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 24, bottom: 12, trailing: 24)
        let button = UIButton(configuration: config)
        button.addTarget(self, action: #selector(tapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [icon, title, body, button])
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
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func tapped() { onAddTapped?() }
}
