import UIKit

final class TaskEditorViewController: UIViewController, UITextFieldDelegate {
    private let viewModel: TaskEditorViewModel

    private let scrollView = UIScrollView()
    private let contentView = UIView()

    private let nameField = TaskEditorViewController.makeField(placeholder: "Drink 2L of water")
    private let emojiField: UITextField = {
        let field = TaskEditorViewController.makeField(placeholder: "💧")
        field.font = .systemFont(ofSize: 26)
        field.textAlignment = .center
        return field
    }()

    private let weekdayPicker = WeekdayPickerView()

    init(editing: HabitTask?) {
        self.viewModel = TaskEditorViewModel(editing: editing)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = viewModel.isEditingExisting ? "Edit habit" : "New habit"
        navigationItem.largeTitleDisplayMode = .never

        let saveButton = UIBarButtonItem(title: "Save", style: .done, target: self, action: #selector(saveTapped))
        saveButton.tintColor = Theme.accent
        navigationItem.rightBarButtonItem = saveButton

        setupLayout()
        bindViewModel()

        if let editing = viewModel.editing {
            nameField.text = editing.name
            emojiField.text = editing.emoji
            weekdayPicker.setSelected(editing.weekdaysSet)
        } else {
            weekdayPicker.setSelected(Set(Weekday.allCases))
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !viewModel.isEditingExisting {
            nameField.becomeFirstResponder()
        }
    }

    private func setupLayout() {
        nameField.delegate = self
        emojiField.delegate = self

        let nameSection = makeSection(
            title: "WHAT'S THE HABIT?",
            subtitle: "Keep it short and specific.",
            field: nameField,
            fieldHeight: 52,
            fieldWidth: nil
        )

        let emojiSection = makeSection(
            title: "PICK AN EMOJI",
            subtitle: "Optional — helps you spot it at a glance.",
            field: emojiField,
            fieldHeight: 64,
            fieldWidth: 80
        )

        let weekdaySection = makeWeekdaySection()

        let mainStack = UIStackView(arrangedSubviews: [nameSection, emojiSection, weekdaySection])
        mainStack.axis = .vertical
        mainStack.spacing = Theme.Spacing.xl
        mainStack.translatesAutoresizingMaskIntoConstraints = false

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        contentView.addSubview(mainStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),

            mainStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Theme.Spacing.l),
            mainStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Theme.Spacing.l),
            mainStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Theme.Spacing.l),
            mainStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Theme.Spacing.xl)
        ])
    }

    private func makeSection(title: String, subtitle: String, field: UITextField,
                             fieldHeight: CGFloat, fieldWidth: CGFloat?) -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.Font.eyebrow()
        titleLabel.textColor = Theme.textSecondary

        let subtitleLabel = UILabel()
        subtitleLabel.text = subtitle
        subtitleLabel.font = Theme.Font.cardSubtitle()
        subtitleLabel.textColor = Theme.textTertiary
        subtitleLabel.numberOfLines = 0

        field.heightAnchor.constraint(equalToConstant: fieldHeight).isActive = true
        let fieldContainer: UIView
        if let fieldWidth {
            let container = UIView()
            field.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(field)
            NSLayoutConstraint.activate([
                field.topAnchor.constraint(equalTo: container.topAnchor),
                field.bottomAnchor.constraint(equalTo: container.bottomAnchor),
                field.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                field.widthAnchor.constraint(equalToConstant: fieldWidth)
            ])
            fieldContainer = container
        } else {
            fieldContainer = field
        }

        let stack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel, fieldContainer])
        stack.axis = .vertical
        stack.spacing = 6
        stack.setCustomSpacing(Theme.Spacing.s, after: subtitleLabel)
        return stack
    }

    private func makeWeekdaySection() -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = "WHEN?"
        titleLabel.font = Theme.Font.eyebrow()
        titleLabel.textColor = Theme.textSecondary

        let subtitleLabel = UILabel()
        subtitleLabel.text = "Pick the days you'll do this habit."
        subtitleLabel.font = Theme.Font.cardSubtitle()
        subtitleLabel.textColor = Theme.textTertiary
        subtitleLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel, weekdayPicker])
        stack.axis = .vertical
        stack.spacing = 6
        stack.setCustomSpacing(Theme.Spacing.m, after: subtitleLabel)
        return stack
    }

    private static func makeField(placeholder: String) -> UITextField {
        let field = UITextField()
        field.placeholder = placeholder
        field.font = Theme.Font.cardTitle()
        field.backgroundColor = .white
        field.layer.cornerRadius = Theme.Radius.tile
        field.layer.cornerCurve = .continuous
        field.layer.borderWidth = 1
        field.layer.borderColor = UIColor(white: 0.92, alpha: 1).cgColor
        field.autocapitalizationType = .sentences
        field.autocorrectionType = .yes
        field.returnKeyType = .next

        // Padding
        let pad = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        field.leftView = pad
        field.leftViewMode = .always
        let padR = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        field.rightView = padR
        field.rightViewMode = .always
        return field
    }

    private func bindViewModel() {
        viewModel.onSuccess = { [weak self] in
            self?.navigationController?.popViewController(animated: true)
        }
        viewModel.onError = { [weak self] error in
            let alert = UIAlertController(title: "Couldn't save",
                                          message: error.localizedDescription,
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self?.present(alert, animated: true)
        }
    }

    @objc private func saveTapped() {
        viewModel.save(
            name: nameField.text ?? "",
            emoji: emojiField.text,
            weekdays: weekdayPicker.selected
        )
    }

    func textField(_ textField: UITextField,
                   shouldChangeCharactersIn range: NSRange,
                   replacementString string: String) -> Bool {
        if textField == nameField {
            let current = textField.text ?? ""
            guard let textRange = Range(range, in: current) else { return true }
            return current.replacingCharacters(in: textRange, with: string).count <= 60
        }
        if textField == emojiField {
            let current = textField.text ?? ""
            guard let textRange = Range(range, in: current) else { return true }
            let updated = current.replacingCharacters(in: textRange, with: string)
            return updated.count <= 1
        }
        return true
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == nameField {
            emojiField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }
}
