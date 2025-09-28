import Foundation
import SwiftUI
import Combine

@MainActor
class StorageManager: ObservableObject {
    static let shared = StorageManager()
    
    @AppStorage("shortcuts") private var shortcutsData: Data = Data()
    @AppStorage("themeSettings") private var themeSettingsData: Data = Data()
    @AppStorage("hasSeenOnboarding") var hasSeenOnboarding: Bool = false
    @AppStorage("lastSyncTimestamp") var lastSyncTimestamp: TimeInterval = 0
    
    @Published var shortcuts: [AppShortcut] = []
    @Published var themeSettings: ThemeSettings = ThemeSettings()
    
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let appGroupID = AppConfig.shared.appGroupID
    
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        loadData()
        setupObservers()
    }
    
    private func loadData() {
        loadShortcuts()
        loadThemeSettings()
        writeToAppGroup()
    }
    
    private func setupObservers() {
        $shortcuts
            .debounce(for: .milliseconds(500), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveShortcuts()
                self?.writeToAppGroup()
            }
            .store(in: &cancellables)
        
        $themeSettings
            .debounce(for: .milliseconds(500), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveThemeSettings()
                self?.writeToAppGroup()
            }
            .store(in: &cancellables)
    }
    
    private func loadShortcuts() {
        if shortcutsData.isEmpty {
            shortcuts = AppShortcut.defaultShortcuts
        } else {
            do {
                shortcuts = try decoder.decode([AppShortcut].self, from: shortcutsData)
            } catch {
                print("Failed to decode shortcuts: \(error)")
                shortcuts = AppShortcut.defaultShortcuts
            }
        }
    }
    
    private func saveShortcuts() {
        do {
            shortcutsData = try encoder.encode(shortcuts)
        } catch {
            print("Failed to encode shortcuts: \(error)")
        }
    }
    
    private func loadThemeSettings() {
        if !themeSettingsData.isEmpty {
            do {
                themeSettings = try decoder.decode(ThemeSettings.self, from: themeSettingsData)
            } catch {
                print("Failed to decode theme settings: \(error)")
                themeSettings = ThemeSettings()
            }
        }
    }
    
    private func saveThemeSettings() {
        do {
            themeSettingsData = try encoder.encode(themeSettings)
        } catch {
            print("Failed to encode theme settings: \(error)")
        }
    }
    
    func addShortcut(_ shortcut: AppShortcut) {
        var newShortcut = shortcut
        newShortcut.sortIndex = shortcuts.count
        shortcuts.append(newShortcut)
    }
    
    func updateShortcut(_ shortcut: AppShortcut) {
        if let index = shortcuts.firstIndex(where: { $0.id == shortcut.id }) {
            var updatedShortcut = shortcut
            updatedShortcut.updateModified()
            shortcuts[index] = updatedShortcut
        }
    }
    
    func deleteShortcut(_ shortcut: AppShortcut) {
        shortcuts.removeAll { $0.id == shortcut.id }
        reorderShortcuts()
    }
    
    func moveShortcuts(from source: IndexSet, to destination: Int) {
        shortcuts.move(fromOffsets: source, toOffset: destination)
        reorderShortcuts()
    }
    
    private func reorderShortcuts() {
        for (index, var shortcut) in shortcuts.enumerated() {
            shortcut.sortIndex = index
            shortcut.updateModified()
            shortcuts[index] = shortcut
        }
    }
    
    func updateTheme(_ newTheme: ThemeSettings) {
        var theme = newTheme
        theme.updateModified()
        themeSettings = theme
    }
    
    func resetToDefaults() {
        shortcuts = AppShortcut.defaultShortcuts
        themeSettings = ThemeSettings()
        hasSeenOnboarding = false
        lastSyncTimestamp = 0
    }
    
    private func writeToAppGroup() {
        guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            print("Failed to get app group container URL")
            return
        }
        
        let widgetDataURL = containerURL.appendingPathComponent("widget_data.json")
        
        let widgetShortcuts = Array(shortcuts.prefix(AppConfig.maxWidgetShortcuts))
        let widgetData = WidgetData(shortcuts: widgetShortcuts, themeSettings: themeSettings)
        
        do {
            let data = try encoder.encode(widgetData)
            try data.write(to: widgetDataURL)
        } catch {
            print("Failed to write widget data: \(error)")
        }
    }
    
    func mergeServerData(shortcuts: [AppShortcut]?, themeSettings: ThemeSettings?) {
        if let serverShortcuts = shortcuts {
            mergeShortcuts(serverShortcuts)
        }
        
        if let serverTheme = themeSettings {
            mergeThemeSettings(serverTheme)
        }
        
        lastSyncTimestamp = Date().timeIntervalSince1970
    }
    
    private func mergeShortcuts(_ serverShortcuts: [AppShortcut]) {
        var mergedShortcuts: [AppShortcut] = []
        let localShortcutDict = Dictionary(uniqueKeysWithValues: shortcuts.map { ($0.id, $0) })
        let serverShortcutDict = Dictionary(uniqueKeysWithValues: serverShortcuts.map { ($0.id, $0) })
        
        let allIDs = Set(shortcuts.map(\.id)).union(Set(serverShortcuts.map(\.id)))
        
        for id in allIDs {
            let localShortcut = localShortcutDict[id]
            let serverShortcut = serverShortcutDict[id]
            
            switch (localShortcut, serverShortcut) {
            case (let local?, let server?):
                mergedShortcuts.append(local.lastModified > server.lastModified ? local : server)
            case (let local?, nil):
                mergedShortcuts.append(local)
            case (nil, let server?):
                mergedShortcuts.append(server)
            case (nil, nil):
                break
            }
        }
        
        self.shortcuts = mergedShortcuts.sorted { $0.sortIndex < $1.sortIndex }
    }
    
    private func mergeThemeSettings(_ serverTheme: ThemeSettings) {
        if serverTheme.lastModified > themeSettings.lastModified {
            themeSettings = serverTheme
        }
    }
}

struct WidgetData: Codable {
    let shortcuts: [AppShortcut]
    let themeSettings: ThemeSettings
    let lastUpdated: Date
    
    init(shortcuts: [AppShortcut], themeSettings: ThemeSettings) {
        self.shortcuts = shortcuts
        self.themeSettings = themeSettings
        self.lastUpdated = Date()
    }
}
