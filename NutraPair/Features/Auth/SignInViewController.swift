import UIKit
import AuthenticationServices
import CryptoKit

final class SignInViewController: UIViewController {
    private let viewModel = SignInViewModel()
    private var currentNonce: String?

    private let gradientView = GradientHeaderView()
    private let appleButton = ASAuthorizationAppleIDButton(
        authorizationButtonType: .signIn,
        authorizationButtonStyle: .black
    )

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        setupLayout()
        bindViewModel()
    }

    private func setupLayout() {
        // Full-bleed gradient
        gradientView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(gradientView)
        NSLayoutConstraint.activate([
            gradientView.topAnchor.constraint(equalTo: view.topAnchor),
            gradientView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            gradientView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            gradientView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Hero icon (sparkles in a circle)
        let iconCircle = UIView()
        iconCircle.backgroundColor = .white.withAlphaComponent(0.85)
        iconCircle.layer.cornerRadius = 44
        iconCircle.layer.shadowColor = UIColor.black.cgColor
        iconCircle.layer.shadowOpacity = 0.08
        iconCircle.layer.shadowRadius = 20
        iconCircle.layer.shadowOffset = CGSize(width: 0, height: 6)
        iconCircle.translatesAutoresizingMaskIntoConstraints = false

        let iconImageView = UIImageView(image: UIImage(
            systemName: "flame.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 38, weight: .semibold)
        ))
        iconImageView.tintColor = Theme.accent
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        iconCircle.addSubview(iconImageView)

        // Titles
        let title = UILabel()
        title.text = "NutraPair"
        title.font = Theme.Font.rounded(size: 44, weight: .heavy)
        title.textColor = Theme.textPrimary
        title.textAlignment = .center

        let subtitle = UILabel()
        subtitle.text = "Build healthy habits.\nKeep your streak alive."
        subtitle.font = Theme.Font.body()
        subtitle.textColor = Theme.textSecondary
        subtitle.numberOfLines = 0
        subtitle.textAlignment = .center

        let titleStack = UIStackView(arrangedSubviews: [iconCircle, title, subtitle])
        titleStack.axis = .vertical
        titleStack.alignment = .center
        titleStack.spacing = Theme.Spacing.m
        titleStack.setCustomSpacing(Theme.Spacing.l, after: iconCircle)
        titleStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleStack)

        // Apple button + footnote
        appleButton.translatesAutoresizingMaskIntoConstraints = false
        appleButton.cornerRadius = Theme.Radius.pill
        appleButton.addTarget(self, action: #selector(appleButtonTapped), for: .touchUpInside)

        let footnote = UILabel()
        footnote.text = "By continuing you agree to be awesome."
        footnote.font = Theme.Font.caption()
        footnote.textColor = Theme.textTertiary
        footnote.textAlignment = .center

        let bottomStack = UIStackView(arrangedSubviews: [appleButton, footnote])
        bottomStack.axis = .vertical
        bottomStack.alignment = .fill
        bottomStack.spacing = Theme.Spacing.s
        bottomStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomStack)

        NSLayoutConstraint.activate([
            iconCircle.widthAnchor.constraint(equalToConstant: 88),
            iconCircle.heightAnchor.constraint(equalToConstant: 88),
            iconImageView.centerXAnchor.constraint(equalTo: iconCircle.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: iconCircle.centerYAnchor),

            titleStack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            titleStack.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -40),
            titleStack.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: Theme.Spacing.l),
            titleStack.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -Theme.Spacing.l),

            bottomStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Theme.Spacing.l),
            bottomStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -Theme.Spacing.l),
            bottomStack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -Theme.Spacing.l),
            appleButton.heightAnchor.constraint(equalToConstant: 52)
        ])
    }

    private func bindViewModel() {
        viewModel.onResult = { [weak self] result in
            switch result {
            case .ready:
                break // AppCoordinator reroutes via .authStateDidChange / .profileDidChange.
            case .failure(let error):
                self?.presentError(error)
            }
        }
    }

    private func presentError(_ error: Error) {
        let alert = UIAlertController(title: "Sign in failed",
                                      message: error.localizedDescription,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    @objc private func appleButtonTapped() {
        let nonce = randomNonceString()
        currentNonce = nonce

        let provider = ASAuthorizationAppleIDProvider()
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }

    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let charset: [Character] =
            Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length
        while remaining > 0 {
            let randoms: [UInt8] = (0..<16).map { _ in
                var random: UInt8 = 0
                _ = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
                return random
            }
            for random in randoms where remaining > 0 {
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remaining -= 1
                }
            }
        }
        return result
    }

    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.map { String(format: "%02x", $0) }.joined()
    }
}

extension SignInViewController: ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let nonce = currentNonce,
              let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8) else {
            presentError(NSError(domain: "SignIn", code: -1,
                                 userInfo: [NSLocalizedDescriptionKey: "Could not read Apple credential."]))
            return
        }
        viewModel.handleAppleCredential(
            idToken: idToken,
            rawNonce: nonce,
            appleFullName: credential.fullName,
            appleEmail: credential.email
        )
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithError error: Error) {
        if (error as NSError).code == ASAuthorizationError.canceled.rawValue { return }
        presentError(error)
    }
}

extension SignInViewController: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return view.window ?? ASPresentationAnchor()
    }
}
