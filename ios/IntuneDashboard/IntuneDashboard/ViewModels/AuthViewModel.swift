import Foundation
import AuthenticationServices

@Observable
final class AuthViewModel: NSObject {
    var isAuthenticated = false
    var isLoading = false
    var errorMessage: String?

    private var backendURL: String {
        UserDefaults.standard.string(forKey: "backendURL") ?? "http://localhost:8000"
    }

    override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSessionExpired),
            name: .sessionExpired,
            object: nil
        )
        Task { await checkSession() }
    }

    @objc private func handleSessionExpired() {
        Task { @MainActor in
            isAuthenticated = false
        }
    }

    func checkSession() async {
        guard KeychainHelper.shared.read(key: "sessionToken") != nil else {
            isAuthenticated = false
            return
        }
        do {
            isAuthenticated = try await NetworkClient.shared.authStatus()
        } catch {
            isAuthenticated = false
        }
    }

    func signIn() {
        guard let loginURL = URL(string: "\(backendURL)/auth/login") else {
            errorMessage = "Invalid backend URL"
            return
        }
        guard let callbackScheme = URL(string: "intuneadmin://auth")?.scheme else { return }

        isLoading = true
        errorMessage = nil

        let session = ASWebAuthenticationSession(
            url: loginURL,
            callbackURLScheme: callbackScheme
        ) { [weak self] callbackURL, error in
            Task { @MainActor [weak self] in
                self?.isLoading = false
                if let error = error as? ASWebAuthenticationSessionError,
                   error.code == .canceledLogin {
                    return
                }
                if let error {
                    self?.errorMessage = error.localizedDescription
                    return
                }
                guard let callbackURL,
                      let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
                      let token = components.queryItems?.first(where: { $0.name == "token" })?.value
                else {
                    self?.errorMessage = "Failed to extract session token from callback"
                    return
                }
                KeychainHelper.shared.save(key: "sessionToken", value: token)
                self?.isAuthenticated = true
            }
        }
        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = false
        session.start()
    }

    func signOut() async {
        try? await NetworkClient.shared.logout()
        isAuthenticated = false
    }
}

extension AuthViewModel: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        ASPresentationAnchor()
    }
}
