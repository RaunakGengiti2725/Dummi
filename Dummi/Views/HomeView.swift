import SwiftUI

struct HomeView: View {
    @StateObject private var storageManager = StorageManager.shared
    @StateObject private var authManager = AuthManager.shared
    @State private var searchText = ""
    @State private var showingSettings = false
    @State private var showingError = false
    @State private var errorMessage = ""
    
    private var filteredShortcuts: [AppShortcut] {
        if searchText.isEmpty {
            return storageManager.shortcuts.filter(\.isEnabled)
        } else {
            return storageManager.shortcuts.filter { shortcut in
                shortcut.isEnabled && shortcut.label.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                backgroundView
                
                VStack(spacing: 0) {
                    shortcutsList
                    
                    Spacer(minLength: 20)
                    
                    bottomControls
                        .padding(.bottom, geometry.safeAreaInsets.bottom + 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, geometry.safeAreaInsets.top + 20)
            }
        }
        .preferredColorScheme(storageManager.themeSettings.colorSchemeMode.colorScheme)
        .accentColor(storageManager.themeSettings.accentColor.color)
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
        .onAppear {
            if !storageManager.hasSeenOnboarding {
                storageManager.hasSeenOnboarding = true
            }
        }
    }
    
    @ViewBuilder
    private var backgroundView: some View {
        switch storageManager.themeSettings.backgroundStyle {
        case .flat:
            Color.clear
        case .gradient:
            LinearGradient(
                colors: [
                    storageManager.themeSettings.accentColor.color.opacity(0.1),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .blur:
            Rectangle()
                .fill(.ultraThinMaterial)
        }
    }
    
    private var shortcutsList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                ForEach(filteredShortcuts) { shortcut in
                    ShortcutRow(shortcut: shortcut) {
                        openShortcut(shortcut)
                    }
                }
                
                if filteredShortcuts.isEmpty && !searchText.isEmpty {
                    Text("no shortcuts found")
                        .font(.system(
                            size: storageManager.themeSettings.typographyScale.fontSize,
                            weight: storageManager.themeSettings.typographyWeight.fontWeight
                        ))
                        .foregroundColor(.secondary)
                        .padding(.top, 40)
                }
            }
            .padding(.vertical, 10)
        }
    }
    
    private var bottomControls: some View {
        VStack(spacing: 16) {
            SearchBar(text: $searchText)
            
            HStack {
                Spacer()
                
                Button(action: { showingSettings = true }) {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(storageManager.themeSettings.accentColor.color)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
    
    private func openShortcut(_ shortcut: AppShortcut) {
        guard let url = shortcut.url else {
            showError("Invalid URL")
            return
        }
        
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url) { success in
                if !success {
                    showError("Failed to open \(shortcut.label)")
                }
            }
            
            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
            impactFeedback.impactOccurred()
        } else {
            showError("Cannot open \(shortcut.label)")
            
            let notificationFeedback = UINotificationFeedbackGenerator()
            notificationFeedback.notificationOccurred(.error)
        }
    }
    
    private func showError(_ message: String) {
        errorMessage = message
        showingError = true
    }
}

struct ShortcutRow: View {
    let shortcut: AppShortcut
    let action: () -> Void
    @StateObject private var storageManager = StorageManager.shared
    
    var body: some View {
        Button(action: action) {
            HStack {
                Text(displayText)
                    .font(.system(
                        size: storageManager.themeSettings.typographyScale.fontSize,
                        weight: storageManager.themeSettings.typographyWeight.fontWeight
                    ))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var displayText: String {
        storageManager.themeSettings.forceLowercase ? shortcut.label.lowercased() : shortcut.label
    }
}

struct SearchBar: View {
    @Binding var text: String
    @StateObject private var storageManager = StorageManager.shared
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .font(.system(size: 16))
            
            TextField("search", text: $text)
                .font(.system(
                    size: storageManager.themeSettings.typographyScale.fontSize * 0.8,
                    weight: storageManager.themeSettings.typographyWeight.fontWeight
                ))
                .textFieldStyle(PlainTextFieldStyle())
                .autocapitalization(.none)
                .disableAutocorrection(true)
            
            if !text.isEmpty {
                Button(action: { text = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.system(size: 16))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

#Preview {
    HomeView()
        .environmentObject(StorageManager.shared)
        .environmentObject(AuthManager.shared)
}
