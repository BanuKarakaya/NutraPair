import UIKit

final class WeekdayPickerView: UIView {
    private(set) var selected: Set<Weekday> = []
    var onChange: ((Set<Weekday>) -> Void)?

    private var buttons: [Weekday: UIButton] = [:]

    init() {
        super.init(frame: .zero)
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        for day in Weekday.allCases {
            let button = UIButton(type: .system)
            button.setTitle(day.shortLabel, for: .normal)
            button.titleLabel?.font = Theme.Font.rounded(size: 15, weight: .bold)
            button.layer.cornerRadius = 24
            button.layer.cornerCurve = .continuous
            button.translatesAutoresizingMaskIntoConstraints = false
            button.heightAnchor.constraint(equalToConstant: 48).isActive = true
            button.tag = day.rawValue
            button.addTarget(self, action: #selector(buttonTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(button)
            buttons[day] = button
        }

        setSelected(selected)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setSelected(_ days: Set<Weekday>) {
        selected = days
        for (day, button) in buttons {
            let isOn = days.contains(day)
            if isOn {
                button.backgroundColor = Theme.accent
                button.setTitleColor(.white, for: .normal)
                button.layer.borderWidth = 0
                button.layer.shadowColor = Theme.accent.cgColor
                button.layer.shadowOpacity = 0.25
                button.layer.shadowRadius = 6
                button.layer.shadowOffset = CGSize(width: 0, height: 3)
            } else {
                button.backgroundColor = .white
                button.setTitleColor(Theme.textSecondary, for: .normal)
                button.layer.borderWidth = 1
                button.layer.borderColor = UIColor(white: 0.88, alpha: 1).cgColor
                button.layer.shadowOpacity = 0
            }
        }
    }

    @objc private func buttonTapped(_ sender: UIButton) {
        guard let day = Weekday(rawValue: sender.tag) else { return }
        if selected.contains(day) {
            selected.remove(day)
        } else {
            selected.insert(day)
        }
        UISelectionFeedbackGenerator().selectionChanged()
        setSelected(selected)
        onChange?(selected)
    }
}
