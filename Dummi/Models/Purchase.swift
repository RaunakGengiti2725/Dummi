import Foundation
import StoreKit

enum OwnershipType: String, CaseIterable, Codable {
    case purchased = "purchased"
    case familyShared = "family_shared"
    case restored = "restored"
    
    var displayName: String {
        switch self {
        case .purchased: return "purchased"
        case .familyShared: return "family shared"
        case .restored: return "restored"
        }
    }
}

enum PurchaseStatus: String, CaseIterable, Codable {
    case verified = "verified"
    case revoked = "revoked"
    case refunded = "refunded"
    case pending = "pending"
    
    var displayName: String {
        switch self {
        case .verified: return "verified"
        case .revoked: return "revoked"
        case .refunded: return "refunded"
        case .pending: return "pending"
        }
    }
}

struct Purchase: Codable, Identifiable, Equatable {
    let id: UUID
    let productId: String
    let transactionId: String
    let purchaseDate: Date
    let ownershipType: OwnershipType
    var status: PurchaseStatus
    let originalTransactionId: String?
    let revocationDate: Date?
    let revocationReason: Int?
    var lastModified: Date
    
    init(
        id: UUID = UUID(),
        productId: String,
        transactionId: String,
        purchaseDate: Date,
        ownershipType: OwnershipType,
        status: PurchaseStatus = .verified,
        originalTransactionId: String? = nil,
        revocationDate: Date? = nil,
        revocationReason: Int? = nil
    ) {
        self.id = id
        self.productId = productId
        self.transactionId = transactionId
        self.purchaseDate = purchaseDate
        self.ownershipType = ownershipType
        self.status = status
        self.originalTransactionId = originalTransactionId
        self.revocationDate = revocationDate
        self.revocationReason = revocationReason
        self.lastModified = Date()
    }
    
    mutating func updateStatus(_ newStatus: PurchaseStatus) {
        status = newStatus
        lastModified = Date()
    }
}

extension Purchase {
    init(from transaction: Transaction, ownershipType: OwnershipType) {
        self.init(
            productId: transaction.productID,
            transactionId: String(transaction.id),
            purchaseDate: transaction.purchaseDate,
            ownershipType: ownershipType,
            status: .verified,
            originalTransactionId: transaction.originalID.map(String.init),
            revocationDate: transaction.revocationDate,
            revocationReason: transaction.revocationReason
        )
    }
}

struct ProductInfo: Identifiable, Equatable {
    let id: String
    let displayName: String
    let description: String
    let price: String
    let product: Product?
    
    init(product: Product) {
        self.id = product.id
        self.displayName = product.displayName
        self.description = product.description
        self.price = product.displayPrice
        self.product = product
    }
    
    init(id: String, displayName: String, description: String, price: String) {
        self.id = id
        self.displayName = displayName
        self.description = description
        self.price = price
        self.product = nil
    }
}
