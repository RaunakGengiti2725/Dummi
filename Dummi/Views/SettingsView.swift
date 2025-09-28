import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var storageManager = StorageManager.shared
    @StateObject private var authManager = AuthManager.shared
    @State private var showingAccount = false
    @State private var showingPurchases = false
    @State private var showingShortcuts = false
    @State private var showingTheme = false
    
    var body: some View {
        NavigationView {
            List {
                accountSection
                
                appearanceSection
                
                shortcutsSection
                
                purchasesSection
                
                aboutSection
            }
            .navigationTitle("settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("done") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showingAccount) {
            AccountView()
        }
        .sheet(isPresented: $showingPurchases) {
            PurchasesView()
        }
        .sheet(isPresented: $showingShortcuts) {
            ShortcutsManagerView()
        }
        .sheet(isPresented: $showingTheme) {
            ThemeSettingsView()
        }
        .preferredColorScheme(storageManager.themeSettings.colorSchemeMode.colorScheme)
        .accentColor(storageManager.themeSettings.accentColor.color)
    }
    
    private var accountSection: some View {
        Section("account") {
            Button(action: { showingAccount = true }) {
                HStack {
                    Image(systemName: authManager.isAuthenticated ? "person.fill" : "person")
                        .foregroundColor(storageManager.themeSettings.accentColor.color)
                        .frame(width: 20)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(authManager.isAuthenticated ? "signed in" : "sign in")
                            .foregroundColor(.primary)
                        
                        if let user = authManager.currentUser {
                            Text(user.email ?? user.id)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else {
                            Text("sync shortcuts and purchases")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    if authManager.isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
    
    private var appearanceSection: some View {
        Section("appearance") {
            Button(action: { showingTheme = true }) {
                HStack {
                    Image(systemName: "paintbrush")
                        .foregroundColor(storageManager.themeSettings.accentColor.color)
                        .frame(width: 20)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("theme")
                            .foregroundColor(.primary)
                        
                        Text("\(storageManager.themeSettings.colorSchemeMode.displayName) • \(storageManager.themeSettings.typographyScale.displayName)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
    
    private var shortcutsSection: some View {
        Section("shortcuts") {
            Button(action: { showingShortcuts = true }) {
                HStack {
                    Image(systemName: "link")
                        .foregroundColor(storageManager.themeSettings.accentColor.color)
                        .frame(width: 20)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("manage shortcuts")
                            .foregroundColor(.primary)
                        
                        Text("\(storageManager.shortcuts.count) shortcuts")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
    
    private var purchasesSection: some View {
        Section("premium") {
            Button(action: { showingPurchases = true }) {
                HStack {
                    Image(systemName: "star")
                        .foregroundColor(storageManager.themeSettings.accentColor.color)
                        .frame(width: 20)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("purchases")
                            .foregroundColor(.primary)
                        
                        Text("manage premium features")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
    
    private var aboutSection: some View {
        Section("about") {
            HStack {
                Image(systemName: "info.circle")
                    .foregroundColor(storageManager.themeSettings.accentColor.color)
                    .frame(width: 20)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("dummi")
                        .foregroundColor(.primary)
                    
                    Text("version 1.0")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            
            if authManager.isAuthenticated, let lastSync = authManager.lastSyncTime {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundColor(storageManager.themeSettings.accentColor.color)
                        .frame(width: 20)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("last sync")
                            .foregroundColor(.primary)
                        
                        Text(lastSync, style: .relative)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
            }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(StorageManager.shared)
        .environmentObject(AuthManager.shared)
}
