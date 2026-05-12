import UIKit

final class TaskRowCell: UITableViewCell {
    static let reuseID = "TaskRowCell"

    private let emojiTile: UIView = {
        let view = UIView()
        view.layer.cornerRadius = Theme.Radius.tile
        view.layer.cornerCurve = .continuous
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    private let emojiLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 22)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.cardTitle()
        label.textColor = Theme.textPrimary
        return label
    }()

    private let scheduleLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.cardSubtitle()
        label.textColor = Theme.textSecondary
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = Theme.card
        accessoryType = .disclosureIndicator
        selectionStyle = .default

        emojiTile.addSubview(emojiLabel)

        let textStack = UIStackView(arrangedSubviews: [nameLabel, scheduleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .leading

        let row = UIStackView(arrangedSubviews: [emojiTile, textStack])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = Theme.Spacing.m
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)

        NSLayoutConstraint.activate([
            emojiTile.widthAnchor.constraint(equalToConstant: 44),
            emojiTile.heightAnchor.constraint(equalToConstant: 44),
            emojiLabel.centerXAnchor.constraint(equalTo: emojiTile.centerXAnchor),
            emojiLabel.centerYAnchor.constraint(equalTo: emojiTile.centerYAnchor),

            row.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(emoji: String?, name: String, weekdays: [Int]) {
        let safeEmoji = (emoji?.isEmpty ?? true) ? "✨" : (emoji ?? "✨")
        emojiLabel.text = safeEmoji
        emojiTile.backgroundColor = safeEmoji.deterministicTileColor
        nameLabel.text = name
        scheduleLabel.text = Self.scheduleLabel(weekdays: weekdays)
    }

    private static func scheduleLabel(weekdays: [Int]) -> String {
        let set = Set(weekdays)
        if set.count == 7 { return "Every day" }
        if set == Set([1, 2, 3, 4, 5]) { return "Weekdays" }
        if set == Set([0, 6]) { return "Weekends" }
        let order: [Weekday] = [.mon, .tue, .wed, .thu, .fri, .sat, .sun]
        let names = order
            .filter { set.contains($0.rawValue) }
            .map { String($0.fullName.prefix(3)) }
        return names.joined(separator: " · ")
    }
}
