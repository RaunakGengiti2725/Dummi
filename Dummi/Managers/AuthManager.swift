import Foundation
import AuthenticationServices
import CryptoKit
import Security
import Combine

@MainActor
class AuthManager: NSObject, ObservableObject {
    static let shared = AuthManager()
    
    @Published var isAuthenticated = false
    @Published var currentUser: UserAccount?
    @Published var isLoading = false
    @Published var lastError: Error?
    @Published var lastSyncTime: Date?
    
    private let supabaseManager = SupabaseManager.shared
    private let storageManager = StorageManager.shared
    private var currentNonce: String?
    private var cancellables = Set<AnyCancellable>()
    
    private override init() {
        super.init()
        loadStoredSession()
        setupSyncTimer()
    }
    
    private func setupSyncTimer() {
        Timer.publish(every: AppConfig.backgroundRefreshInterval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                if self?.isAuthenticated == true {
                    Task {
                        await self?.syncData()
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    private func loadStoredSession() {
        if let sessionData = loadFromKeychain(key: "auth_session"),
           let session = try? JSONDecoder().decode(AuthSession.self, from: sessionData) {
            
            if !session.isExpired {
                currentUser = session.user
                isAuthenticated = true
                
                if session.isExpiringSoon {
                    Task {
                        await refreshSession()
                    }
                }
            } else {
                clearStoredSession()
            }
        }
    }
    
    func signInWithApple() async {
        isLoading = true
        lastError = nil
        
        do {
            let nonce = randomNonceString()
            currentNonce = nonce
            
            let request = ASAuthorizationAppleIDProvider().createRequest()
            request.requestedScopes = [.email]
            request.nonce = sha256(nonce)
            
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            controller.performRequests()
            
        } catch {
            lastError = error
            isLoading = false
        }
    }
    
    func signInWithEmail(_ email: String) async {
        isLoading = true
        lastError = nil
        
        do {
            try await supabaseManager.signInWithEmail(email)
            isLoading = false
        } catch {
            lastError = error
            isLoading = false
        }
    }
    
    func verifyEmailOTP(email: String, token: String) async {
        isLoading = true
        lastError = nil
        
        do {
            let session = try await supabaseManager.verifyOTP(email: email, token: token)
            await handleSuccessfulAuth(session)
        } catch {
            lastError = error
            isLoading = false
        }
    }
    
    func signOut() async {
        isLoading = true
        
        do {
            try await supabaseManager.signOut()
            await handleSignOut()
        } catch {
            lastError = error
            await handleSignOut()
        }
        
        isLoading = false
    }
    
    func deleteAccount() async {
        isLoading = true
        lastError = nil
        
        do {
            try await supabaseManager.deleteAccount()
            await handleSignOut()
            storageManager.resetToDefaults()
        } catch {
            lastError = error
        }
        
        isLoading = false
    }
    
    private func handleSuccessfulAuth(_ session: AuthSession) async {
        currentUser = session.user
        isAuthenticated = true
        isLoading = false
        
        saveToKeychain(key: "auth_session", data: try! JSONEncoder().encode(session))
        
        await syncData()
    }
    
    private func handleSignOut() async {
        currentUser = nil
        isAuthenticated = false
        lastSyncTime = nil
        clearStoredSession()
    }
    
    private func refreshSession() async {
        do {
            let session = try await supabaseManager.refreshSession()
            currentUser = session.user
            saveToKeychain(key: "auth_session", data: try! JSONEncoder().encode(session))
        } catch {
            await handleSignOut()
        }
    }
    
    func syncData() async {
        guard isAuthenticated else { return }
        
        do {
            try await supabaseManager.upsertUserSettings(
                shortcuts: storageManager.shortcuts,
                themeSettings: storageManager.themeSettings
            )
            
            if let serverData = try await supabaseManager.fetchUserSettings() {
                storageManager.mergeServerData(
                    shortcuts: serverData.shortcuts,
                    themeSettings: serverData.themeSettings
                )
            }
            
            lastSyncTime = Date()
            lastError = nil
            
        } catch {
            lastError = error
        }
    }
    
    private func saveToKeychain(key: String, data: Data) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }
    
    private func loadFromKeychain(key: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        return status == errSecSuccess ? result as? Data : nil
    }
    
    private func clearStoredSession() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "auth_session"
        ]
        SecItemDelete(query as CFDictionary)
    }
    
    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length
        
        while remainingLength > 0 {
            let randoms: [UInt8] = (0..<16).map { _ in
                var random: UInt8 = 0
                let errorCode = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
                if errorCode != errSecSuccess {
                    fatalError("Unable to generate nonce. SecRandomCopyBytes failed with OSStatus \(errorCode)")
                }
                return random
            }
            
            randoms.forEach { random in
                if remainingLength == 0 {
                    return
                }
                
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }
        
        return result
    }
    
    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        let hashString = hashedData.compactMap {
            String(format: "%02x", $0)
        }.joined()
        
        return hashString
    }
}

extension AuthManager: ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        Task {
            do {
                guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
                      let nonce = currentNonce,
                      let appleIDToken = appleIDCredential.identityToken,
                      let idTokenString = String(data: appleIDToken, encoding: .utf8) else {
                    throw AuthError.invalidCredentials
                }
                
                let session = try await supabaseManager.signInWithApple(
                    idToken: idTokenString,
                    nonce: nonce
                )
                
                await handleSuccessfulAuth(session)
                
            } catch {
                lastError = error
                isLoading = false
            }
        }
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        lastError = error
        isLoading = false
    }
}

extension AuthManager: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            fatalError("No window available")
        }
        return window
    }
}

enum AuthError: LocalizedError {
    case invalidCredentials
    case networkError
    case unknownError
    
    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Invalid credentials provided"
        case .networkError:
            return "Network connection error"
        case .unknownError:
            return "An unknown error occurred"
        }
    }
}
