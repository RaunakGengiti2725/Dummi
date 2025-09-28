import Foundation

enum AuthProvider: String, CaseIterable, Codable {
    case apple = "apple"
    case email = "email"
    
    var displayName: String {
        switch self {
        case .apple: return "Sign in with Apple"
        case .email: return "Email"
        }
    }
}

struct UserAccount: Codable, Equatable {
    let id: String
    let email: String?
    let provider: AuthProvider
    let createdAt: Date
    let lastSignIn: Date
    
    init(id: String, email: String?, provider: AuthProvider, createdAt: Date = Date(), lastSignIn: Date = Date()) {
        self.id = id
        self.email = email
        self.provider = provider
        self.createdAt = createdAt
        self.lastSignIn = lastSignIn
    }
}

struct AuthSession: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: Date
    let user: UserAccount
    
    var isExpired: Bool {
        Date() >= expiresAt
    }
    
    var isExpiringSoon: Bool {
        let fiveMinutesFromNow = Date().addingTimeInterval(300)
        return fiveMinutesFromNow >= expiresAt
    }
}
