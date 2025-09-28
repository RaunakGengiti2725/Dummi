import SwiftUI

struct ShortcutsManagerView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var storageManager = StorageManager.shared
    @State private var showingAddShortcut = false
    @State private var editingShortcut: AppShortcut?
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if storageManager.shortcuts.isEmpty {
                    emptyStateView
                } else {
                    shortcutsList
                }
            }
            .navigationTitle("shortcuts")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("done") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddShortcut = true }) {
                        Image(systemName: "plus")
                    }
                    .disabled(storageManager.shortcuts.count >= AppConfig.maxShortcuts)
                }
            }
            .sheet(isPresented: $showingAddShortcut) {
                ShortcutEditorView(shortcut: nil) { shortcut in
                    storageManager.addShortcut(shortcut)
                }
            }
            .sheet(item: $editingShortcut) { shortcut in
                ShortcutEditorView(shortcut: shortcut) { updatedShortcut in
                    storageManager.updateShortcut(updatedShortcut)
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
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "link.circle")
                .font(.system(size: 60))
                .foregroundColor(storageManager.themeSettings.accentColor.color)
            
            VStack(spacing: 8) {
                Text("no shortcuts")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("add shortcuts to quickly access your favorite apps and websites")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Button(action: { showingAddShortcut = true }) {
                Text("add shortcut")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 140, height: 44)
                    .background(storageManager.themeSettings.accentColor.color)
                    .cornerRadius(22)
            }
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var shortcutsList: some View {
        List {
            ForEach(storageManager.shortcuts) { shortcut in
                ShortcutManagerRow(shortcut: shortcut) {
                    editingShortcut = shortcut
                } onDelete: {
                    storageManager.deleteShortcut(shortcut)
                } onToggle: { isEnabled in
                    var updatedShortcut = shortcut
                    updatedShortcut.isEnabled = isEnabled
                    storageManager.updateShortcut(updatedShortcut)
                }
            }
            .onMove(perform: storageManager.moveShortcuts)
            
            if storageManager.shortcuts.count < AppConfig.maxShortcuts {
                Button(action: { showingAddShortcut = true }) {
                    HStack {
                        Image(systemName: "plus.circle")
                            .foregroundColor(storageManager.themeSettings.accentColor.color)
                        
                        Text("add shortcut")
                            .foregroundColor(storageManager.themeSettings.accentColor.color)
                    }
                }
            }
            
            Section {
                Text("you can add up to \(AppConfig.maxShortcuts) shortcuts. the first \(AppConfig.maxWidgetShortcuts) enabled shortcuts will appear in the widget.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .listStyle(InsetGroupedListStyle())
    }
}

struct ShortcutManagerRow: View {
    let shortcut: AppShortcut
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onToggle: (Bool) -> Void
    @StateObject private var storageManager = StorageManager.shared
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(shortcut.label)
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(shortcut.isEnabled ? .primary : .secondary)
                
                Text(shortcut.urlString)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            HStack(spacing: 12) {
                if !shortcut.isValidURL {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(.orange)
                        .font(.caption)
                }
                
                Toggle("", isOn: Binding(
                    get: { shortcut.isEnabled },
                    set: onToggle
                ))
                .labelsHidden()
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onEdit()
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", role: .destructive) {
                onDelete()
            }
            
            Button("Edit") {
                onEdit()
            }
            .tint(storageManager.themeSettings.accentColor.color)
        }
    }
}

struct ShortcutEditorView: View {
    @Environment(\.dismiss) private var dismiss
    let shortcut: AppShortcut?
    let onSave: (AppShortcut) -> Void
    
    @State private var label = ""
    @State private var urlString = ""
    @State private var isEnabled = true
    @State private var showingURLHelp = false
    @StateObject private var storageManager = StorageManager.shared
    
    private var isEditing: Bool {
        shortcut != nil
    }
    
    private var isValidInput: Bool {
        !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("details") {
                    TextField("label", text: $label)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    TextField("url", text: $urlString)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .keyboardType(.URL)
                    
                    Toggle("enabled", isOn: $isEnabled)
                }
                
                Section {
                    Button("url scheme help") {
                        showingURLHelp = true
                    }
                    .foregroundColor(storageManager.themeSettings.accentColor.color)
                } footer: {
                    Text("use url schemes to open apps directly. for example: 'sms:' for messages, 'tel:' for phone")
                        .font(.caption)
                }
                
                if !urlString.isEmpty {
                    Section("preview") {
                        HStack {
                            Text(storageManager.themeSettings.forceLowercase ? label.lowercased() : label)
                                .font(.system(
                                    size: storageManager.themeSettings.typographyScale.fontSize,
                                    weight: storageManager.themeSettings.typographyWeight.fontWeight
                                ))
                            
                            Spacer()
                            
                            if let url = URL(string: urlString), UIApplication.shared.canOpenURL(url) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            } else {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "edit shortcut" : "add shortcut")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("save") {
                        saveShortcut()
                    }
                    .disabled(!isValidInput)
                }
            }
            .sheet(isPresented: $showingURLHelp) {
                URLSchemeHelpView()
            }
        }
        .onAppear {
            if let shortcut = shortcut {
                label = shortcut.label
                urlString = shortcut.urlString
                isEnabled = shortcut.isEnabled
            }
        }
        .preferredColorScheme(storageManager.themeSettings.colorSchemeMode.colorScheme)
        .accentColor(storageManager.themeSettings.accentColor.color)
    }
    
    private func saveShortcut() {
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let newShortcut = AppShortcut(
            id: shortcut?.id ?? UUID(),
            label: trimmedLabel,
            urlString: trimmedURL,
            isEnabled: isEnabled,
            sortIndex: shortcut?.sortIndex ?? 0
        )
        
        onSave(newShortcut)
        dismiss()
    }
}

struct URLSchemeHelpView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var storageManager = StorageManager.shared
    
    private let urlSchemes = [
        ("Messages", "sms:"),
        ("Phone", "tel:"),
        ("Mail", "mailto:"),
        ("Safari", "http://"),
        ("Settings", "App-Prefs:"),
        ("Photos", "photos-redirect://"),
        ("Notes", "mobilenotes://"),
        ("Calendar", "calshow://"),
        ("Maps", "maps://"),
        ("Music", "music://"),
        ("App Store", "itms-apps://"),
        ("FaceTime", "facetime://"),
        ("Contacts", "contacts://"),
        ("Clock", "clock-alarm://"),
        ("Weather", "weather://")
    ]
    
    var body: some View {
        NavigationView {
            List {
                Section("common url schemes") {
                    ForEach(urlSchemes, id: \.0) { app, scheme in
                        HStack {
                            Text(app)
                                .font(.body)
                            
                            Spacer()
                            
                            Text(scheme)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color(.systemGray6))
                                .cornerRadius(4)
                        }
                    }
                }
                
                Section {
                    Text("you can also use regular web urls (http:// or https://) to open websites in safari")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("url schemes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("done") {
                        dismiss()
                    }
                }
            }
        }
        .preferredColorScheme(storageManager.themeSettings.colorSchemeMode.colorScheme)
        .accentColor(storageManager.themeSettings.accentColor.color)
    }
}

#Preview {
    ShortcutsManagerView()
        .environmentObject(StorageManager.shared)
}
