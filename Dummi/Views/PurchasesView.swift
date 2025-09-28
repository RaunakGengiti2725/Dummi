import SwiftUI

struct PurchasesView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var purchaseManager = PurchaseManager.shared
    @StateObject private var authManager = AuthManager.shared
    @StateObject private var storageManager = StorageManager.shared
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    
                    if !purchaseManager.products.isEmpty {
                        productsSection
                    }
                    
                    if authManager.isAuthenticated && !purchaseManager.purchaseHistory.isEmpty {
                        historySection
                    }
                    
                    restoreSection
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .navigationTitle("purchases")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("done") {
                        dismiss()
                    }
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
        .preferredColorScheme(storageManager.themeSettings.colorSchemeMode.colorScheme)
        .accentColor(storageManager.themeSettings.accentColor.color)
    }
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "star.circle.fill")
                .font(.system(size: 50))
                .foregroundColor(storageManager.themeSettings.accentColor.color)
            
            VStack(spacing: 8) {
                Text("dummi premium")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("unlock additional features and support development")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }
    
    private var productsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("available products")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVStack(spacing: 12) {
                ForEach(purchaseManager.products) { product in
                    ProductRow(product: product) {
                        purchaseProduct(product)
                    }
                }
            }
        }
    }
    
    private var historySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("purchase history")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVStack(spacing: 8) {
                ForEach(purchaseManager.purchaseHistory) { purchase in
                    PurchaseHistoryRow(purchase: purchase)
                }
            }
        }
    }
    
    private var restoreSection: some View {
        VStack(spacing: 12) {
            Button(action: restorePurchases) {
                HStack {
                    if purchaseManager.isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                            .tint(.white)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                    
                    Text("restore purchases")
                        .font(.system(size: 16, weight: .medium))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(storageManager.themeSettings.accentColor.color)
                .cornerRadius(12)
            }
            .disabled(purchaseManager.isLoading)
            
            Text("restore previous purchases made with this apple id")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
    }
    
    private func purchaseProduct(_ product: ProductInfo) {
        Task {
            do {
                let purchase = try await purchaseManager.purchase(product)
                if purchase != nil {
                    // Purchase successful
                }
            } catch {
                showError(error.localizedDescription)
            }
        }
    }
    
    private func restorePurchases() {
        Task {
            do {
                try await purchaseManager.restorePurchases()
            } catch {
                showError(error.localizedDescription)
            }
        }
    }
    
    private func showError(_ message: String) {
        errorMessage = message
        showingError = true
    }
}

struct ProductRow: View {
    let product: ProductInfo
    let action: () -> Void
    @StateObject private var purchaseManager = PurchaseManager.shared
    @StateObject private var storageManager = StorageManager.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(product.displayName)
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text(product.description)
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(product.price)
                        .font(.title3)
                        .fontWeight(.semibold)
                    
                    if purchaseManager.hasActivePurchase(for: product.id) {
                        Text("owned")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
            }
            
            if !purchaseManager.hasActivePurchase(for: product.id) {
                Button(action: action) {
                    HStack {
                        if purchaseManager.isLoading {
                            ProgressView()
                                .scaleEffect(0.8)
                                .tint(.white)
                        }
                        
                        Text("purchase")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(storageManager.themeSettings.accentColor.color)
                    .cornerRadius(8)
                }
                .disabled(purchaseManager.isLoading)
            }
        }
        .padding(16)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct PurchaseHistoryRow: View {
    let purchase: Purchase
    @StateObject private var storageManager = StorageManager.shared
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(purchase.productId)
                    .font(.body)
                    .fontWeight(.medium)
                
                Text(purchase.purchaseDate, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(purchase.status.displayName)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(statusColor)
                
                Text(purchase.ownershipType.displayName)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
    
    private var statusColor: Color {
        switch purchase.status {
        case .verified:
            return .green
        case .pending:
            return .orange
        case .revoked, .refunded:
            return .red
        }
    }
}

#Preview {
    PurchasesView()
        .environmentObject(PurchaseManager.shared)
        .environmentObject(AuthManager.shared)
        .environmentObject(StorageManager.shared)
}
