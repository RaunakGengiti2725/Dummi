import Foundation
import StoreKit
import Combine

@MainActor
class PurchaseManager: ObservableObject {
    static let shared = PurchaseManager()
    
    @Published var products: [ProductInfo] = []
    @Published var purchaseHistory: [Purchase] = []
    @Published var isLoading = false
    @Published var lastError: Error?
    
    private let supabaseManager = SupabaseManager.shared
    private let authManager = AuthManager.shared
    private var updateListenerTask: Task<Void, Error>?
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        updateListenerTask = listenForTransactions()
        loadProducts()
        
        authManager.$isAuthenticated
            .sink { [weak self] isAuthenticated in
                if isAuthenticated {
                    Task {
                        await self?.loadPurchaseHistory()
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    deinit {
        updateListenerTask?.cancel()
    }
    
    private func loadProducts() {
        Task {
            isLoading = true
            
            do {
                let storeProducts = try await Product.products(for: AppConfig.productIdentifiers)
                products = storeProducts.map { ProductInfo(product: $0) }
                lastError = nil
            } catch {
                lastError = error
                products = AppConfig.productIdentifiers.map { id in
                    ProductInfo(id: id, displayName: id, description: "Product unavailable", price: "N/A")
                }
            }
            
            isLoading = false
        }
    }
    
    func purchase(_ productInfo: ProductInfo) async throws -> Purchase? {
        guard let product = productInfo.product else {
            throw PurchaseError.productNotAvailable
        }
        
        isLoading = true
        defer { isLoading = false }
        
        let result = try await product.purchase()
        
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await transaction.finish()
            
            let purchase = Purchase(from: transaction, ownershipType: .purchased)
            
            if authManager.isAuthenticated {
                try await supabaseManager.insertPurchase(purchase)
                await loadPurchaseHistory()
            }
            
            return purchase
            
        case .userCancelled:
            return nil
            
        case .pending:
            throw PurchaseError.transactionPending
            
        @unknown default:
            throw PurchaseError.unknownResult
        }
    }
    
    func restorePurchases() async throws {
        isLoading = true
        defer { isLoading = false }
        
        var restoredPurchases: [Purchase] = []
        
        for await result in Transaction.currentEntitlements {
            let transaction = try checkVerified(result)
            let purchase = Purchase(from: transaction, ownershipType: .restored)
            restoredPurchases.append(purchase)
            
            if authManager.isAuthenticated {
                try await supabaseManager.insertPurchase(purchase)
            }
        }
        
        if authManager.isAuthenticated {
            await loadPurchaseHistory()
        }
        
        if restoredPurchases.isEmpty {
            throw PurchaseError.noPurchasesToRestore
        }
    }
    
    private func loadPurchaseHistory() async {
        guard authManager.isAuthenticated else {
            purchaseHistory = []
            return
        }
        
        do {
            purchaseHistory = try await supabaseManager.fetchPurchases()
            lastError = nil
        } catch {
            lastError = error
            purchaseHistory = []
        }
    }
    
    private func listenForTransactions() -> Task<Void, Error> {
        return Task.detached {
            for await result in Transaction.updates {
                do {
                    let transaction = try self.checkVerified(result)
                    await self.handleTransactionUpdate(transaction)
                } catch {
                    await MainActor.run {
                        self.lastError = error
                    }
                }
            }
        }
    }
    
    private func handleTransactionUpdate(_ transaction: Transaction) async {
        let purchase = Purchase(from: transaction, ownershipType: .purchased)
        
        if authManager.isAuthenticated {
            do {
                let status: PurchaseStatus
                if let revocationDate = transaction.revocationDate {
                    status = .revoked
                } else if transaction.isUpgraded {
                    status = .refunded
                } else {
                    status = .verified
                }
                
                try await supabaseManager.updatePurchaseStatus(
                    transactionId: String(transaction.id),
                    status: status
                )
                
                await loadPurchaseHistory()
            } catch {
                lastError = error
            }
        }
        
        await transaction.finish()
    }
    
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw PurchaseError.failedVerification
        case .verified(let safe):
            return safe
        }
    }
    
    func hasActivePurchase(for productId: String) -> Bool {
        return purchaseHistory.contains { purchase in
            purchase.productId == productId && 
            purchase.status == .verified &&
            purchase.revocationDate == nil
        }
    }
    
    func hasAnyActivePurchase() -> Bool {
        return purchaseHistory.contains { purchase in
            purchase.status == .verified && purchase.revocationDate == nil
        }
    }
}

enum PurchaseError: LocalizedError {
    case productNotAvailable
    case failedVerification
    case transactionPending
    case noPurchasesToRestore
    case unknownResult
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .productNotAvailable:
            return "Product is not available for purchase"
        case .failedVerification:
            return "Purchase verification failed"
        case .transactionPending:
            return "Transaction is pending approval"
        case .noPurchasesToRestore:
            return "No purchases found to restore"
        case .unknownResult:
            return "Unknown purchase result"
        case .networkError:
            return "Network error occurred during purchase"
        }
    }
}
