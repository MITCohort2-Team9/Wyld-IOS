import Foundation
import Observation
import AuthenticationServices
import Security
import UIKit
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

struct AuthenticatedUser: Equatable, Sendable {
    enum Provider: String, Sendable { case apple, google, email }
    let id: String
    let provider: Provider
    let email: String?
    let displayName: String?
}

enum AuthError: LocalizedError {
    case invalidEmail
    case weakPassword
    case backendNotConfigured
    case googleNotConfigured
    case noPresenter
    case missingToken

    var errorDescription: String? {
        switch self {
        case .invalidEmail:
            return "Enter a valid email address."
        case .weakPassword:
            return "Use at least 8 characters for your password."
        case .backendNotConfigured:
            return "Email accounts aren’t available yet. Use Apple or Google for now."
        case .googleNotConfigured:
            return "Google sign-in isn’t set up in this build yet."
        case .noPresenter:
            return "Couldn’t open the sign-in window. Please try again."
        case .missingToken:
            return "Sign-in didn’t return a valid token. Please try again."
        }
    }
}

/// INTEGRATION POINT — authentication backend.
/// Where provider tokens are verified and WYLD accounts are created.
/// Replace `PendingAuthBackend` with your real server implementation.
protocol AuthBackend: Sendable {
    /// Verify Apple's identity token on the server and return the WYLD account.
    func exchangeApple(identityToken: Data, userID: String, email: String?, name: String?) async throws -> AuthenticatedUser
    /// Verify Google's ID token on the server and return the WYLD account.
    func exchangeGoogle(idToken: String, userID: String, email: String?, name: String?) async throws -> AuthenticatedUser
    func emailSignUp(email: String, password: String) async throws -> AuthenticatedUser
    func emailSignIn(email: String, password: String) async throws -> AuthenticatedUser
}

/// Default backend until a server exists.
/// Apple and Google: trusts the on-device provider response (a real
/// provider sign-in) but does NOT verify the token server-side yet. That
/// verification must be added before launch.
/// Email: always fails with `.backendNotConfigured` — never fakes success.
struct PendingAuthBackend: AuthBackend {
    func exchangeApple(identityToken: Data, userID: String, email: String?, name: String?) async throws -> AuthenticatedUser {
        AuthenticatedUser(id: userID, provider: .apple, email: email, displayName: name)
    }
    func exchangeGoogle(idToken: String, userID: String, email: String?, name: String?) async throws -> AuthenticatedUser {
        AuthenticatedUser(id: userID, provider: .google, email: email, displayName: name)
    }
    func emailSignUp(email: String, password: String) async throws -> AuthenticatedUser { throw AuthError.backendNotConfigured }
    func emailSignIn(email: String, password: String) async throws -> AuthenticatedUser { throw AuthError.backendNotConfigured }
}

/// Drives the account screen and the email forms. One instance is shared by
/// the account, sign-up and login screens so loading and error states stay
/// consistent while navigating between them.
@MainActor
@Observable
final class AuthenticationService {
    enum Status: Equatable { case idle, working, failed(String) }
    var status: Status = .idle

    @ObservationIgnored private let backend: AuthBackend
    init(backend: AuthBackend = PendingAuthBackend()) { self.backend = backend }

    // MARK: Apple

    func configure(_ request: ASAuthorizationAppleIDRequest) {
        request.requestedScopes = [.fullName, .email]
    }

    func handleApple(_ result: Result<ASAuthorization, Error>) async -> AuthenticatedUser? {
        switch result {
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code == .canceled { status = .idle; return nil }
            status = .failed("Apple sign-in didn’t finish. Please try again.")
            return nil
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let token = credential.identityToken else {
                status = .failed(AuthError.missingToken.localizedDescription); return nil
            }
            status = .working
            let name = credential.fullName.flatMap { PersonNameComponentsFormatter().string(from: $0) }
            do {
                let user = try await backend.exchangeApple(identityToken: token, userID: credential.user,
                                                           email: credential.email, name: name)
                KeychainStore.save(user.id, for: "wyld.auth.userID")
                status = .idle
                return user
            } catch {
                status = .failed(error.localizedDescription); return nil
            }
        }
    }

    // MARK: Google (official GoogleSignIn SDK, v7+)

    func signInWithGoogle() async -> AuthenticatedUser? {
        #if canImport(GoogleSignIn)
        guard let presenter = UIApplication.shared.topViewController else {
            status = .failed(AuthError.noPresenter.localizedDescription); return nil
        }
        status = .working
        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter)
            guard let idToken = result.user.idToken?.tokenString, let userID = result.user.userID else {
                status = .failed(AuthError.missingToken.localizedDescription); return nil
            }
            let user = try await backend.exchangeGoogle(idToken: idToken, userID: userID,
                                                        email: result.user.profile?.email,
                                                        name: result.user.profile?.name)
            KeychainStore.save(user.id, for: "wyld.auth.userID")
            status = .idle
            return user
        } catch {
            if let gError = error as? GIDSignInError, gError.code == .canceled { status = .idle; return nil }
            status = .failed("Google sign-in didn’t finish. Please try again.")
            return nil
        }
        #else
        status = .failed(AuthError.googleNotConfigured.localizedDescription)
        return nil
        #endif
    }

    // MARK: Email

    /// Basic client-side validation. The server must validate again.
    static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespaces)
        return trimmed.range(of: #"^[^@\s]+@[^@\s]+\.[^@\s]{2,}$"#, options: .regularExpression) != nil
    }

    func email(signUp: Bool, email: String, password: String) async -> AuthenticatedUser? {
        guard Self.isValidEmail(email) else { status = .failed(AuthError.invalidEmail.localizedDescription); return nil }
        guard !signUp || password.count >= 8 else { status = .failed(AuthError.weakPassword.localizedDescription); return nil }
        status = .working
        do {
            let user = signUp ? try await backend.emailSignUp(email: email, password: password)
                              : try await backend.emailSignIn(email: email, password: password)
            KeychainStore.save(user.id, for: "wyld.auth.userID")
            status = .idle
            return user
        } catch {
            status = .failed(error.localizedDescription); return nil
        }
    }
}

// MARK: - Helpers

extension UIApplication {
    /// Top-most view controller of the active window, used to present provider sign-in UIs.
    var topViewController: UIViewController? {
        let scene = connectedScenes.compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive } ?? connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}

/// Minimal Keychain wrapper — stores only the account identifier, never passwords.
enum KeychainStore {
    static func save(_ value: String, for key: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrAccount as String: key]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }
}
