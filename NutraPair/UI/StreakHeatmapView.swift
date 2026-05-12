import UIKit

/// 13-week × 7-day calendar heatmap. Columns = ISO week (rightmost = current week).
/// Rows = weekday with row 0 = Sunday, matching the app's `Weekday` enum.
final class StreakHeatmapView: UIView {

    private static let columns = 13
    private static let rows = 7
    private static let cellSize: CGFloat = 18
    private static let cellGap: CGFloat = 4

    private var cells: [[UIView]] = [] // [col][row]
    private let monthLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.Font.eyebrow()
        label.textColor = Theme.textTertiary
        label.textAlignment = .left
        return label
    }()
    private let legend = LegendView()

    init() {
        super.init(frame: .zero)
        buildGrid()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func buildGrid() {
        let gridStack = UIStackView()
        gridStack.axis = .horizontal
        gridStack.spacing = Self.cellGap
        gridStack.alignment = .top
        gridStack.translatesAutoresizingMaskIntoConstraints = false

        for col in 0..<Self.columns {
            let column = UIStackView()
            column.axis = .vertical
            column.spacing = Self.cellGap
            var colCells: [UIView] = []
            for _ in 0..<Self.rows {
                let cell = UIView()
                cell.backgroundColor = Self.color(forCount: 0)
                cell.layer.cornerRadius = 4
                cell.layer.cornerCurve = .continuous
                cell.translatesAutoresizingMaskIntoConstraints = false
                cell.widthAnchor.constraint(equalToConstant: Self.cellSize).isActive = true
                cell.heightAnchor.constraint(equalToConstant: Self.cellSize).isActive = true
                column.addArrangedSubview(cell)
                colCells.append(cell)
            }
            cells.append(colCells)
            gridStack.addArrangedSubview(column)
            _ = col
        }

        monthLabel.translatesAutoresizingMaskIntoConstraints = false
        legend.translatesAutoresizingMaskIntoConstraints = false

        addSubview(monthLabel)
        addSubview(gridStack)
        addSubview(legend)

        NSLayoutConstraint.activate([
            monthLabel.topAnchor.constraint(equalTo: topAnchor),
            monthLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            monthLabel.trailingAnchor.constraint(equalTo: trailingAnchor),

            gridStack.topAnchor.constraint(equalTo: monthLabel.bottomAnchor, constant: 10),
            gridStack.leadingAnchor.constraint(equalTo: leadingAnchor),

            legend.topAnchor.constraint(equalTo: gridStack.bottomAnchor, constant: 10),
            legend.trailingAnchor.constraint(equalTo: trailingAnchor),
            legend.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    /// Apply a per-day completion count dictionary. Missing keys → 0.
    func configure(history: [Date: Int]) {
        let calendar = DateProvider.calendar
        let today = calendar.startOfDay(for: Date())

        // Build a list of 13 weeks × 7 days, ending with the current week.
        // The rightmost column contains today; that column's row index is today's weekday.
        guard let weekday = calendar.dateComponents([.weekday], from: today).weekday else { return }
        let todayRow = weekday - 1 // Calendar: Sun = 1; our rows: Sun = 0

        // The Saturday of the current week (last day of column 12, row 6).
        // Compute by stepping forward (6 - todayRow) days from today.
        guard let saturdayOfThisWeek = calendar.date(byAdding: .day, value: 6 - todayRow, to: today) else { return }

        // For each cell (col, row), date = saturdayOfThisWeek - ((columns-1-col) weeks + (6 - row) days)
        var monthsSeen = Set<Int>()
        var monthLabelText = ""

        for col in 0..<Self.columns {
            for row in 0..<Self.rows {
                let daysBack = ((Self.columns - 1 - col) * 7) + (6 - row)
                guard let cellDate = calendar.date(byAdding: .day, value: -daysBack, to: saturdayOfThisWeek) else { continue }
                let key = calendar.startOfDay(for: cellDate)
                let count = history[key] ?? 0
                let cell = cells[col][row]
                cell.backgroundColor = Self.color(forCount: count)
                // Future dates (greater than today) should remain faded — we never enter them here
                // because saturdayOfThisWeek - 0 is the rightmost Saturday which could be after today,
                // so mark anything after today specially:
                if cellDate > today {
                    cell.backgroundColor = UIColor.clear
                    cell.layer.borderWidth = 1
                    cell.layer.borderColor = UIColor(white: 0.93, alpha: 1).cgColor
                } else {
                    cell.layer.borderWidth = 0
                }

                let m = calendar.component(.month, from: cellDate)
                if !monthsSeen.contains(m), col == 0, row == 0 {
                    monthsSeen.insert(m)
                }
            }
        }

        // Compute date range label.
        if let leftDate = calendar.date(byAdding: .day, value: -((Self.columns - 1) * 7 + 6), to: saturdayOfThisWeek) {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            let left = formatter.string(from: leftDate)
            let right = formatter.string(from: today)
            monthLabelText = "\(left.uppercased()) – \(right.uppercased())"
        }
        monthLabel.text = monthLabelText
    }

    static func color(forCount count: Int) -> UIColor {
        switch count {
        case ...0:  return UIColor(white: 0.91, alpha: 1.0)
        case 1...2: return Theme.peachMid
        case 3...4: return Theme.accent.withAlphaComponent(0.85)
        default:    return Theme.accentDeep
        }
    }
}

private final class LegendView: UIView {
    init() {
        super.init(frame: .zero)
        let lessLabel = UILabel()
        lessLabel.text = "Less"
        lessLabel.font = .systemFont(ofSize: 11, weight: .medium)
        lessLabel.textColor = Theme.textTertiary

        let moreLabel = UILabel()
        moreLabel.text = "More"
        moreLabel.font = .systemFont(ofSize: 11, weight: .medium)
        moreLabel.textColor = Theme.textTertiary

        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false

        stack.addArrangedSubview(lessLabel)
        for count in [0, 1, 3, 5] {
            let sq = UIView()
            sq.backgroundColor = StreakHeatmapView.color(forCount: count)
            sq.layer.cornerRadius = 3
            sq.translatesAutoresizingMaskIntoConstraints = false
            sq.widthAnchor.constraint(equalToConstant: 12).isActive = true
            sq.heightAnchor.constraint(equalToConstant: 12).isActive = true
            stack.addArrangedSubview(sq)
        }
        stack.addArrangedSubview(moreLabel)

        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
