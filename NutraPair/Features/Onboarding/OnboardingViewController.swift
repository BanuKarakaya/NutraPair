import UIKit

final class OnboardingViewController: UIViewController, UITextFieldDelegate {
    private let viewModel = OnboardingViewModel()
    private let gradientView = GradientHeaderView()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Welcome 👋"
        label.font = Theme.Font.display()
        label.textColor = Theme.textPrimary
        return label
    }()
    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.text = "What should we call you?\nThis is how you'll appear in NutraPair."
        label.font = Theme.Font.body()
        label.textColor = Theme.textSecondary
        label.numberOfLines = 0
        return label
    }()

    private let nameField: UITextField = {
        let field = UITextField()
        field.placeholder = "Your name"
        field.font = Theme.Font.cardTitle()
        field.backgroundColor = .white
        field.layer.cornerRadius = Theme.Radius.tile
        field.layer.cornerCurve = .continuous
        field.layer.borderWidth = 1
        field.layer.borderColor = UIColor(white: 0.92, alpha: 1).cgColor
        field.autocapitalizationType = .words
        field.autocorrectionType = .no
        field.returnKeyType = .done

        let pad = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        field.leftView = pad
        field.leftViewMode = .always
        let padR = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        field.rightView = padR
        field.rightViewMode = .always
        return field
    }()

    private let continueButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = Theme.accent
        config.baseForegroundColor = .white
        var attr = AttributedString("Continue")
        attr.font = Theme.Font.bodyEmphasis()
        config.attributedTitle = attr
        config.cornerStyle = .capsule
        let button = UIButton(configuration: config)
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        setupLayout()
        bindViewModel()
        nameField.delegate = self
        continueButton.addTarget(self, action: #selector(continueTapped), for: .touchUpInside)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        nameField.becomeFirstResponder()
    }

    private func setupLayout() {
        let headerStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        headerStack.axis = .vertical
        headerStack.spacing = 8
        gradientView.contentStack.addArrangedSubview(headerStack)

        gradientView.translatesAutoresizingMaskIntoConstraints = false
        nameField.translatesAutoresizingMaskIntoConstraints = false
        continueButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(gradientView)
        view.addSubview(nameField)
        view.addSubview(continueButton)

        NSLayoutConstraint.activate([
            gradientView.topAnchor.constraint(equalTo: view.topAnchor),
            gradientView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            gradientView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            nameField.topAnchor.constraint(equalTo: gradientView.bottomAnchor, constant: Theme.Spacing.l),
            nameField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Theme.Spacing.l),
            nameField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -Theme.Spacing.l),
            nameField.heightAnchor.constraint(equalToConstant: 52),

            continueButton.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -Theme.Spacing.m),
            continueButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Theme.Spacing.l),
            continueButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -Theme.Spacing.l),
            continueButton.heightAnchor.constraint(equalToConstant: 52)
        ])
    }

    private func bindViewModel() {
        viewModel.onSuccess = { /* AppCoordinator reroutes via .profileDidChange */ }
        viewModel.onError = { [weak self] error in
            let alert = UIAlertController(title: "Couldn't save",
                                          message: error.localizedDescription,
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self?.present(alert, animated: true)
        }
    }

    @objc private func continueTapped() {
        viewModel.submit(displayName: nameField.text ?? "")
    }

    func textField(_ textField: UITextField,
                   shouldChangeCharactersIn range: NSRange,
                   replacementString string: String) -> Bool {
        let current = textField.text ?? ""
        guard let textRange = Range(range, in: current) else { return true }
        return current.replacingCharacters(in: textRange, with: string).count <= 40
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        continueTapped()
        return true
    }
}
