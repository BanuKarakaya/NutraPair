import UIKit

final class GradientHeaderView: UIView {
    private let gradientLayer = CAGradientLayer()

    let contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = Theme.Spacing.m
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    init(colors: [UIColor] = [Theme.peachTop, Theme.peachMid, Theme.peachBottom]) {
        super.init(frame: .zero)
        gradientLayer.colors = colors.map(\.cgColor)
        gradientLayer.locations = [0.0, 0.45, 1.0]
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
        layer.insertSublayer(gradientLayer, at: 0)

        addSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.l),
            contentStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.l),
            contentStack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: Theme.Spacing.m),
            contentStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Theme.Spacing.l)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }
}
