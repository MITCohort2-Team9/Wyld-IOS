import Foundation

// MARK: - Auth

enum AuthError: Error {
    case invalidCredentials
    case socialSignInFailed
}

/// Stubbed auth backend. Replace these bodies with real calls
/// (Sign in with Apple via AuthenticationServices, Google SDK, your API).
struct AuthService {
    /// Stub: always succeeds after a short delay.
    func signInWithApple() async throws {
        try await Task.sleep(for: .seconds(1.5))
    }

    /// Stub: always succeeds after a short delay.
    func signInWithGoogle() async throws {
        try await Task.sleep(for: .seconds(1.5))
    }

    /// Stub: rejects passwords shorter than 8 characters so the error state can be tested.
    func signIn(email: String, password: String) async throws {
        try await Task.sleep(for: .seconds(1))
        if password.count < 8 {
            throw AuthError.invalidCredentials
        }
    }

    func createAccount(name: String, email: String, password: String) async throws {
        try await Task.sleep(for: .seconds(1))
    }

    func sendPasswordReset(to email: String) async throws {
        try await Task.sleep(for: .seconds(1))
    }
}
