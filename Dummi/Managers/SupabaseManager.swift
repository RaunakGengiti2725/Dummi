import Foundation
import Supabase
import Combine

@MainActor
class SupabaseManager: ObservableObject {
    static let shared = SupabaseManager()
    
    private let client: SupabaseClient
    
    @Published var isConnected = false
    @Published var lastError: Error?
    
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        self.client = SupabaseClient(
            supabaseURL: URL(string: AppConfig.shared.supabaseURL)!,
            supabaseKey: AppConfig.shared.supabaseAnonKey
        )
        
        setupConnectionMonitoring()
    }
    
    private func setupConnectionMonitoring() {
        Timer.publish(every: 30, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                Task {
                    await self?.checkConnection()
                }
            }
            .store(in: &cancellables)
    }
    
    private func checkConnection() async {
        do {
            let _: [String: String] = try await client.from("user_settings").select("id").limit(1).execute().value
            isConnected = true
            lastError = nil
        } catch {
            isConnected = false
            lastError = error
        }
    }
    
    func signInWithApple(idToken: String, nonce: String) async throws -> AuthSession {
        let response = try await client.auth.signInWithIdToken(
            credentials: .init(
                provider: .apple,
                idToken: idToken,
                nonce: nonce
            )
        )
        
        return try createAuthSession(from: response)
    }
    
    func signInWithEmail(_ email: String) async throws {
        try await client.auth.signInWithOTP(
            email: email,
            redirectTo: URL(string: "dummi://auth/callback")
        )
    }
    
    func verifyOTP(email: String, token: String) async throws -> AuthSession {
        let response = try await client.auth.verifyOTP(
            email: email,
            token: token,
            type: .email
        )
        
        return try createAuthSession(from: response)
    }
    
    func signOut() async throws {
        try await client.auth.signOut()
    }
    
    func deleteAccount() async throws {
        guard let userId = client.auth.currentUser?.id else {
            throw SupabaseError.noCurrentUser
        }
        
        try await client.from("user_settings").delete().eq("user_id", value: userId).execute()
        try await client.from("user_purchases").delete().eq("user_id", value: userId).execute()
        
        try await signOut()
    }
    
    func refreshSession() async throws -> AuthSession {
        let response = try await client.auth.refreshSession()
        return try createAuthSession(from: response)
    }
    
    private func createAuthSession(from response: AuthResponse) throws -> AuthSession {
        guard let session = response.session,
              let user = response.user else {
            throw SupabaseError.invalidAuthResponse
        }
        
        let userAccount = UserAccount(
            id: user.id.uuidString,
            email: user.email,
            provider: user.appMetadata["provider"] as? String == "apple" ? .apple : .email,
            createdAt: user.createdAt,
            lastSignIn: user.lastSignInAt ?? Date()
        )
        
        return AuthSession(
            accessToken: session.accessToken,
            refreshToken: session.refreshToken ?? "",
            expiresAt: Date(timeIntervalSince1970: TimeInterval(session.expiresAt)),
            user: userAccount
        )
    }
    
    func upsertUserSettings(shortcuts: [AppShortcut], themeSettings: ThemeSettings) async throws {
        guard let userId = client.auth.currentUser?.id else {
            throw SupabaseError.noCurrentUser
        }
        
        let settingsData = UserSettingsData(
            userId: userId.uuidString,
            shortcuts: shortcuts,
            themeSettings: themeSettings,
            lastModified: Date()
        )
        
        try await client.from("user_settings")
            .upsert(settingsData)
            .execute()
    }
    
    func fetchUserSettings() async throws -> (shortcuts: [AppShortcut], themeSettings: ThemeSettings)? {
        guard let userId = client.auth.currentUser?.id else {
            throw SupabaseError.noCurrentUser
        }
        
        let response: [UserSettingsData] = try await client.from("user_settings")
            .select()
            .eq("user_id", value: userId.uuidString)
            .execute()
            .value
        
        guard let settingsData = response.first else {
            return nil
        }
        
        return (shortcuts: settingsData.shortcuts, themeSettings: settingsData.themeSettings)
    }
    
    func insertPurchase(_ purchase: Purchase) async throws {
        guard let userId = client.auth.currentUser?.id else {
            throw SupabaseError.noCurrentUser
        }
        
        let purchaseData = UserPurchaseData(
            id: purchase.id.uuidString,
            userId: userId.uuidString,
            productId: purchase.productId,
            transactionId: purchase.transactionId,
            purchaseDate: purchase.purchaseDate,
            ownershipType: purchase.ownershipType.rawValue,
            status: purchase.status.rawValue,
            originalTransactionId: purchase.originalTransactionId,
            revocationDate: purchase.revocationDate,
            revocationReason: purchase.revocationReason,
            lastModified: purchase.lastModified
        )
        
        try await client.from("user_purchases")
            .insert(purchaseData)
            .execute()
    }
    
    func fetchPurchases() async throws -> [Purchase] {
        guard let userId = client.auth.currentUser?.id else {
            throw SupabaseError.noCurrentUser
        }
        
        let response: [UserPurchaseData] = try await client.from("user_purchases")
            .select()
            .eq("user_id", value: userId.uuidString)
            .order("purchase_date", ascending: false)
            .execute()
            .value
        
        return response.compactMap { data in
            guard let id = UUID(uuidString: data.id),
                  let ownershipType = OwnershipType(rawValue: data.ownershipType),
                  let status = PurchaseStatus(rawValue: data.status) else {
                return nil
            }
            
            return Purchase(
                id: id,
                productId: data.productId,
                transactionId: data.transactionId,
                purchaseDate: data.purchaseDate,
                ownershipType: ownershipType,
                status: status,
                originalTransactionId: data.originalTransactionId,
                revocationDate: data.revocationDate,
                revocationReason: data.revocationReason
            )
        }
    }
    
    func updatePurchaseStatus(transactionId: String, status: PurchaseStatus) async throws {
        guard let userId = client.auth.currentUser?.id else {
            throw SupabaseError.noCurrentUser
        }
        
        try await client.from("user_purchases")
            .update([
                "status": status.rawValue,
                "last_modified": Date()
            ])
            .eq("user_id", value: userId.uuidString)
            .eq("transaction_id", value: transactionId)
            .execute()
    }
}

enum SupabaseError: LocalizedError {
    case noCurrentUser
    case invalidAuthResponse
    case networkError
    case serverError(String)
    
    var errorDescription: String? {
        switch self {
        case .noCurrentUser:
            return "No authenticated user found"
        case .invalidAuthResponse:
            return "Invalid authentication response"
        case .networkError:
            return "Network connection error"
        case .serverError(let message):
            return "Server error: \(message)"
        }
    }
}

private struct UserSettingsData: Codable {
    let userId: String
    let shortcuts: [AppShortcut]
    let themeSettings: ThemeSettings
    let lastModified: Date
    
    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case shortcuts
        case themeSettings = "theme_settings"
        case lastModified = "last_modified"
    }
}

private struct UserPurchaseData: Codable {
    let id: String
    let userId: String
    let productId: String
    let transactionId: String
    let purchaseDate: Date
    let ownershipType: String
    let status: String
    let originalTransactionId: String?
    let revocationDate: Date?
    let revocationReason: Int?
    let lastModified: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case productId = "product_id"
        case transactionId = "transaction_id"
        case purchaseDate = "purchase_date"
        case ownershipType = "ownership_type"
        case status
        case originalTransactionId = "original_transaction_id"
        case revocationDate = "revocation_date"
        case revocationReason = "revocation_reason"
        case lastModified = "last_modified"
    }
}
