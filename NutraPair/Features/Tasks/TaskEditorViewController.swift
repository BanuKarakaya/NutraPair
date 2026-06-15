import UIKit

final class TaskEditorViewController: UIViewController, UITextFieldDelegate {
    private let viewModel: TaskEditorViewModel

    private let scrollView = UIScrollView()
    private let contentView = UIView()

    // Live preview card mirroring what shows on the Today screen.
    private let previewCard = TaskCardView()

    // Details card (emoji picker + name field)
    private let detailsCard: UIView = {
        let v = UIView(); v.applyCardStyle(); v.translatesAutoresizingMaskIntoConstraints = false; return v
    }()
    private let emojiScrollView = UIScrollView()
    private let emojiStack = UIStackView()
    private let nameField: UITextField = TaskEditorViewController.makeField(placeholder: "Drink 2L of water")
    private let separator: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor(white: 0.93, alpha: 1)
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    // Schedule card (preset chips + weekday picker)
    private let scheduleCard: UIView = {
        let v = UIView(); v.applyCardStyle(); v.translatesAutoresizingMaskIntoConstraints = false; return v
    }()
    private let chipEveryDay = ScheduleChip(title: "Every day")
    private let chipWeekdays = ScheduleChip(title: "Weekdays")
    private let chipWeekends = ScheduleChip(title: "Weekends")
    private let weekdayPicker = WeekdayPickerView()

    // Sticky save button
    private let saveButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = Theme.accent
        config.baseForegroundColor = .white
        var attr = AttributedString("Save habit")
        attr.font = Theme.Font.bodyEmphasis()
        config.attributedTitle = attr
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 24, bottom: 14, trailing: 24)
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let curatedEmojis = [
        "✨", "💧", "🏃‍♀️", "🧘", "🍎", "🥗",
        "🌱", "☀️", "🌙", "📚", "💪", "🌸",
        "🥛", "🥑", "🍵", "🧠", "❤️", "🦷"
    ]
    private var selectedEmoji: String = "✨"
    private var emojiButtons: [String: UIButton] = [:]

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

        setupLayout()
        wireActions()
        bindViewModel()

        if let editing = viewModel.editing {
            nameField.text = editing.name
            selectedEmoji = editing.emoji?.isEmpty == false ? editing.emoji! : "✨"
            weekdayPicker.setSelected(editing.weekdaysSet)
        } else {
            weekdayPicker.setSelected(Set(Weekday.allCases))
        }

        renderEmojiSelection()
        updatePresetChips()
        updatePreview()
        updateSaveEnabled()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !viewModel.isEditingExisting {
            nameField.becomeFirstResponder()
        }
    }

    // MARK: - Layout

    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        view.addSubview(saveButton)
        scrollView.addSubview(contentView)

        previewCard.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(previewCard)
        contentView.addSubview(detailsCard)
        contentView.addSubview(scheduleCard)

        buildDetailsCard()
        buildScheduleCard()

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: saveButton.topAnchor, constant: -Theme.Spacing.s),

            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),

            previewCard.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Theme.Spacing.m),
            previewCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Theme.Spacing.m),
            previewCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Theme.Spacing.m),

            detailsCard.topAnchor.constraint(equalTo: previewCard.bottomAnchor, constant: Theme.Spacing.l),
            detailsCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Theme.Spacing.m),
            detailsCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Theme.Spacing.m),

            scheduleCard.topAnchor.constraint(equalTo: detailsCard.bottomAnchor, constant: Theme.Spacing.m),
            scheduleCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Theme.Spacing.m),
            scheduleCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Theme.Spacing.m),
            scheduleCard.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Theme.Spacing.l),

            saveButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Theme.Spacing.l),
            saveButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -Theme.Spacing.l),
            saveButton.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -Theme.Spacing.m)
        ])

        // Make the preview look like a real task card by giving it a fixed height feel.
        previewCard.configure(emoji: selectedEmoji, name: "Habit preview", subtitle: nil, isCompleted: false)
    }

    private func buildDetailsCard() {
        let emojiEyebrow = makeEyebrow("EMOJI")
        let nameEyebrow = makeEyebrow("NAME")

        emojiScrollView.translatesAutoresizingMaskIntoConstraints = false
        emojiScrollView.showsHorizontalScrollIndicator = false
        emojiScrollView.contentInset = UIEdgeInsets(top: 0, left: Theme.Spacing.m, bottom: 0, right: Theme.Spacing.m)

        emojiStack.axis = .horizontal
        emojiStack.spacing = 10
        emojiStack.translatesAutoresizingMaskIntoConstraints = false
        emojiScrollView.addSubview(emojiStack)

        for emoji in curatedEmojis {
            let button = makeEmojiButton(emoji)
            emojiButtons[emoji] = button
            emojiStack.addArrangedSubview(button)
        }

        nameField.delegate = self
        nameField.translatesAutoresizingMaskIntoConstraints = false
        nameField.returnKeyType = .done

        emojiEyebrow.translatesAutoresizingMaskIntoConstraints = false
        nameEyebrow.translatesAutoresizingMaskIntoConstraints = false

        detailsCard.addSubview(emojiEyebrow)
        detailsCard.addSubview(emojiScrollView)
        detailsCard.addSubview(separator)
        detailsCard.addSubview(nameEyebrow)
        detailsCard.addSubview(nameField)

        NSLayoutConstraint.activate([
            emojiEyebrow.topAnchor.constraint(equalTo: detailsCard.topAnchor, constant: Theme.Spacing.m),
            emojiEyebrow.leadingAnchor.constraint(equalTo: detailsCard.leadingAnchor, constant: Theme.Spacing.m + Theme.Spacing.s),

            emojiScrollView.topAnchor.constraint(equalTo: emojiEyebrow.bottomAnchor, constant: 10),
            emojiScrollView.leadingAnchor.constraint(equalTo: detailsCard.leadingAnchor),
            emojiScrollView.trailingAnchor.constraint(equalTo: detailsCard.trailingAnchor),
            emojiScrollView.heightAnchor.constraint(equalToConstant: 52),

            emojiStack.topAnchor.constraint(equalTo: emojiScrollView.topAnchor),
            emojiStack.bottomAnchor.constraint(equalTo: emojiScrollView.bottomAnchor),
            emojiStack.leadingAnchor.constraint(equalTo: emojiScrollView.leadingAnchor),
            emojiStack.trailingAnchor.constraint(equalTo: emojiScrollView.trailingAnchor),
            emojiStack.heightAnchor.constraint(equalTo: emojiScrollView.heightAnchor),

            separator.topAnchor.constraint(equalTo: emojiScrollView.bottomAnchor, constant: Theme.Spacing.m),
            separator.leadingAnchor.constraint(equalTo: detailsCard.leadingAnchor, constant: Theme.Spacing.m),
            separator.trailingAnchor.constraint(equalTo: detailsCard.trailingAnchor, constant: -Theme.Spacing.m),
            separator.heightAnchor.constraint(equalToConstant: 1),

            nameEyebrow.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: Theme.Spacing.m),
            nameEyebrow.leadingAnchor.constraint(equalTo: detailsCard.leadingAnchor, constant: Theme.Spacing.m + Theme.Spacing.s),

            nameField.topAnchor.constraint(equalTo: nameEyebrow.bottomAnchor, constant: 6),
            nameField.leadingAnchor.constraint(equalTo: detailsCard.leadingAnchor, constant: Theme.Spacing.m),
            nameField.trailingAnchor.constraint(equalTo: detailsCard.trailingAnchor, constant: -Theme.Spacing.m),
            nameField.heightAnchor.constraint(equalToConstant: 48),
            nameField.bottomAnchor.constraint(equalTo: detailsCard.bottomAnchor, constant: -Theme.Spacing.m)
        ])
    }

    private func buildScheduleCard() {
        let eyebrow = makeEyebrow("SCHEDULE")
        eyebrow.translatesAutoresizingMaskIntoConstraints = false

        let chipRow = UIStackView(arrangedSubviews: [chipEveryDay, chipWeekdays, chipWeekends])
        chipRow.axis = .horizontal
        chipRow.spacing = 8
        chipRow.distribution = .fillEqually
        chipRow.translatesAutoresizingMaskIntoConstraints = false

        weekdayPicker.translatesAutoresizingMaskIntoConstraints = false

        scheduleCard.addSubview(eyebrow)
        scheduleCard.addSubview(chipRow)
        scheduleCard.addSubview(weekdayPicker)

        NSLayoutConstraint.activate([
            eyebrow.topAnchor.constraint(equalTo: scheduleCard.topAnchor, constant: Theme.Spacing.m),
            eyebrow.leadingAnchor.constraint(equalTo: scheduleCard.leadingAnchor, constant: Theme.Spacing.m + Theme.Spacing.s),

            chipRow.topAnchor.constraint(equalTo: eyebrow.bottomAnchor, constant: 10),
            chipRow.leadingAnchor.constraint(equalTo: scheduleCard.leadingAnchor, constant: Theme.Spacing.m),
            chipRow.trailingAnchor.constraint(equalTo: scheduleCard.trailingAnchor, constant: -Theme.Spacing.m),

            weekdayPicker.topAnchor.constraint(equalTo: chipRow.bottomAnchor, constant: Theme.Spacing.m),
            weekdayPicker.leadingAnchor.constraint(equalTo: scheduleCard.leadingAnchor, constant: Theme.Spacing.m),
            weekdayPicker.trailingAnchor.constraint(equalTo: scheduleCard.trailingAnchor, constant: -Theme.Spacing.m),
            weekdayPicker.bottomAnchor.constraint(equalTo: scheduleCard.bottomAnchor, constant: -Theme.Spacing.m)
        ])
    }

    private func makeEyebrow(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.textSecondary
        return label
    }

    private func makeEmojiButton(_ emoji: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(emoji, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 26)
        button.layer.cornerRadius = 26
        button.layer.cornerCurve = .continuous
        button.layer.borderWidth = 2
        button.layer.borderColor = UIColor.clear.cgColor
        button.translatesAutoresizingMaskIntoConstraints = false
        button.widthAnchor.constraint(equalToConstant: 52).isActive = true
        button.heightAnchor.constraint(equalToConstant: 52).isActive = true
        button.addAction(UIAction { [weak self] _ in
            UISelectionFeedbackGenerator().selectionChanged()
            self?.selectedEmoji = emoji
            self?.renderEmojiSelection()
            self?.updatePreview()
        }, for: .touchUpInside)
        return button
    }

    private static func makeField(placeholder: String) -> UITextField {
        let field = UITextField()
        field.placeholder = placeholder
        field.font = Theme.Font.cardTitle()
        field.backgroundColor = UIColor(white: 0.97, alpha: 1)
        field.layer.cornerRadius = Theme.Radius.tile
        field.layer.cornerCurve = .continuous
        field.autocapitalizationType = .sentences
        field.autocorrectionType = .yes
        field.returnKeyType = .done

        let pad = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        field.leftView = pad
        field.leftViewMode = .always
        let padR = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        field.rightView = padR
        field.rightViewMode = .always
        return field
    }

    // MARK: - Actions / bindings

    private func wireActions() {
        nameField.addTarget(self, action: #selector(nameChanged), for: .editingChanged)
        weekdayPicker.onChange = { [weak self] _ in
            self?.updatePresetChips()
            self?.updateSaveEnabled()
        }
        chipEveryDay.onTap = { [weak self] in self?.applyPreset(Set(Weekday.allCases)) }
        chipWeekdays.onTap = { [weak self] in self?.applyPreset([.mon, .tue, .wed, .thu, .fri]) }
        chipWeekends.onTap = { [weak self] in self?.applyPreset([.sat, .sun]) }
        saveButton.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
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

    private func applyPreset(_ days: Set<Weekday>) {
        UISelectionFeedbackGenerator().selectionChanged()
        weekdayPicker.setSelected(days)
        updatePresetChips()
        updateSaveEnabled()
    }

    @objc private func nameChanged() {
        updatePreview()
        updateSaveEnabled()
    }

    @objc private func saveTapped() {
        viewModel.save(
            name: nameField.text ?? "",
            emoji: selectedEmoji,
            weekdays: weekdayPicker.selected
        )
    }

    // MARK: - State rendering

    private func renderEmojiSelection() {
        for (emoji, button) in emojiButtons {
            let isSelected = emoji == selectedEmoji
            button.backgroundColor = isSelected ? Theme.accent.withAlphaComponent(0.12) : emoji.deterministicTileColor
            button.layer.borderColor = isSelected ? Theme.accent.cgColor : UIColor.clear.cgColor
        }
        // If the saved emoji isn't in the curated list, no button shows selected — preview still reflects it.
    }

    private func updatePresetChips() {
        let s = weekdayPicker.selected
        chipEveryDay.isSelected = s == Set(Weekday.allCases)
        chipWeekdays.isSelected = s == [.mon, .tue, .wed, .thu, .fri]
        chipWeekends.isSelected = s == [.sat, .sun]
    }

    private func updatePreview() {
        let name = nameField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        previewCard.configure(
            emoji: selectedEmoji,
            name: name.isEmpty ? "Habit preview" : name,
            subtitle: nil,
            isCompleted: false
        )
    }

    private func updateSaveEnabled() {
        let nameOk = !(nameField.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        let daysOk = !weekdayPicker.selected.isEmpty
        let enabled = nameOk && daysOk
        saveButton.isEnabled = enabled
        saveButton.alpha = enabled ? 1.0 : 0.45
    }

    // MARK: - UITextFieldDelegate

    func textField(_ textField: UITextField,
                   shouldChangeCharactersIn range: NSRange,
                   replacementString string: String) -> Bool {
        let current = textField.text ?? ""
        guard let textRange = Range(range, in: current) else { return true }
        return current.replacingCharacters(in: textRange, with: string).count <= 60
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}

// MARK: - ScheduleChip

private final class ScheduleChip: UIControl {
    private let label = UILabel()
    var onTap: (() -> Void)?

    override var isSelected: Bool {
        didSet { applyStyle() }
    }

    init(title: String) {
        super.init(frame: .zero)
        label.text = title
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12)
        ])
        layer.cornerRadius = 16
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
        applyStyle()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func tapped() { onTap?() }

    private func applyStyle() {
        if isSelected {
            backgroundColor = Theme.accent
            label.textColor = .white
            layer.borderColor = Theme.accent.cgColor
        } else {
            backgroundColor = .white
            label.textColor = Theme.textPrimary
            layer.borderColor = UIColor(white: 0.90, alpha: 1).cgColor
        }
    }
}
