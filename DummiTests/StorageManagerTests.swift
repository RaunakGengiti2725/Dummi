import XCTest
@testable import Dummi

@MainActor
final class StorageManagerTests: XCTestCase {
    
    var storageManager: StorageManager!
    
    override func setUpWithError() throws {
        // Create a fresh instance for each test
        storageManager = StorageManager.shared
        
        // Reset to defaults
        storageManager.resetToDefaults()
    }
    
    override func tearDownWithError() throws {
        storageManager = nil
    }
    
    // MARK: - Shortcut Management Tests
    
    func testAddShortcut() throws {
        let initialCount = storageManager.shortcuts.count
        let newShortcut = AppShortcut(label: "Test", urlString: "https://test.com")
        
        storageManager.addShortcut(newShortcut)
        
        XCTAssertEqual(storageManager.shortcuts.count, initialCount + 1)
        XCTAssertTrue(storageManager.shortcuts.contains { $0.id == newShortcut.id })
        XCTAssertEqual(storageManager.shortcuts.last?.sortIndex, initialCount)
    }
    
    func testUpdateShortcut() throws {
        let shortcut = AppShortcut(label: "Original", urlString: "https://original.com")
        storageManager.addShortcut(shortcut)
        
        var updatedShortcut = shortcut
        updatedShortcut.label = "Updated"
        updatedShortcut.urlString = "https://updated.com"
        
        storageManager.updateShortcut(updatedShortcut)
        
        let foundShortcut = storageManager.shortcuts.first { $0.id == shortcut.id }
        XCTAssertNotNil(foundShortcut)
        XCTAssertEqual(foundShortcut?.label, "Updated")
        XCTAssertEqual(foundShortcut?.urlString, "https://updated.com")
    }
    
    func testDeleteShortcut() throws {
        let shortcut = AppShortcut(label: "To Delete", urlString: "https://delete.com")
        storageManager.addShortcut(shortcut)
        
        let initialCount = storageManager.shortcuts.count
        storageManager.deleteShortcut(shortcut)
        
        XCTAssertEqual(storageManager.shortcuts.count, initialCount - 1)
        XCTAssertFalse(storageManager.shortcuts.contains { $0.id == shortcut.id })
    }
    
    func testMoveShortcuts() throws {
        // Add multiple shortcuts
        let shortcut1 = AppShortcut(label: "First", urlString: "https://first.com")
        let shortcut2 = AppShortcut(label: "Second", urlString: "https://second.com")
        let shortcut3 = AppShortcut(label: "Third", urlString: "https://third.com")
        
        storageManager.addShortcut(shortcut1)
        storageManager.addShortcut(shortcut2)
        storageManager.addShortcut(shortcut3)
        
        // Move first shortcut to the end
        let sourceIndex = IndexSet(integer: 0)
        storageManager.moveShortcuts(from: sourceIndex, to: 3)
        
        // Verify the order changed and sort indices are updated
        XCTAssertEqual(storageManager.shortcuts[0].label, "Second")
        XCTAssertEqual(storageManager.shortcuts[1].label, "Third")
        XCTAssertEqual(storageManager.shortcuts[2].label, "First")
        
        // Verify sort indices are correct
        for (index, shortcut) in storageManager.shortcuts.enumerated() {
            XCTAssertEqual(shortcut.sortIndex, index)
        }
    }
    
    // MARK: - Theme Management Tests
    
    func testUpdateTheme() throws {
        var newTheme = ThemeSettings()
        newTheme.colorSchemeMode = .dark
        newTheme.typographyScale = .large
        newTheme.forceLowercase = false
        
        let originalModified = newTheme.lastModified
        
        // Wait to ensure timestamp difference
        Thread.sleep(forTimeInterval: 0.01)
        
        storageManager.updateTheme(newTheme)
        
        XCTAssertEqual(storageManager.themeSettings.colorSchemeMode, .dark)
        XCTAssertEqual(storageManager.themeSettings.typographyScale, .large)
        XCTAssertFalse(storageManager.themeSettings.forceLowercase)
        XCTAssertGreaterThan(storageManager.themeSettings.lastModified, originalModified)
    }
    
    // MARK: - Data Merging Tests
    
    func testMergeShortcutsLastWriteWins() throws {
        // Create local shortcut
        let localShortcut = AppShortcut(label: "Local", urlString: "https://local.com")
        storageManager.addShortcut(localShortcut)
        
        // Wait to ensure timestamp difference
        Thread.sleep(forTimeInterval: 0.01)
        
        // Create server shortcut with same ID but newer timestamp
        var serverShortcut = localShortcut
        serverShortcut.label = "Server"
        serverShortcut.urlString = "https://server.com"
        serverShortcut.lastModified = Date()
        
        storageManager.mergeServerData(shortcuts: [serverShortcut], themeSettings: nil)
        
        let mergedShortcut = storageManager.shortcuts.first { $0.id == localShortcut.id }
        XCTAssertNotNil(mergedShortcut)
        XCTAssertEqual(mergedShortcut?.label, "Server")
        XCTAssertEqual(mergedShortcut?.urlString, "https://server.com")
    }
    
    func testMergeShortcutsLocalNewer() throws {
        // Create server shortcut with older timestamp
        let pastDate = Date().addingTimeInterval(-3600) // 1 hour ago
        var serverShortcut = AppShortcut(label: "Server", urlString: "https://server.com")
        serverShortcut.lastModified = pastDate
        
        // Create local shortcut with same ID but newer timestamp
        var localShortcut = serverShortcut
        localShortcut.label = "Local"
        localShortcut.urlString = "https://local.com"
        localShortcut.lastModified = Date()
        
        storageManager.addShortcut(localShortcut)
        storageManager.mergeServerData(shortcuts: [serverShortcut], themeSettings: nil)
        
        let mergedShortcut = storageManager.shortcuts.first { $0.id == localShortcut.id }
        XCTAssertNotNil(mergedShortcut)
        XCTAssertEqual(mergedShortcut?.label, "Local")
        XCTAssertEqual(mergedShortcut?.urlString, "https://local.com")
    }
    
    func testMergeThemeSettings() throws {
        // Set local theme
        var localTheme = ThemeSettings()
        localTheme.colorSchemeMode = .light
        localTheme.typographyScale = .small
        storageManager.updateTheme(localTheme)
        
        // Wait to ensure timestamp difference
        Thread.sleep(forTimeInterval: 0.01)
        
        // Create server theme with newer timestamp
        var serverTheme = ThemeSettings()
        serverTheme.colorSchemeMode = .dark
        serverTheme.typographyScale = .large
        serverTheme.lastModified = Date()
        
        storageManager.mergeServerData(shortcuts: nil, themeSettings: serverTheme)
        
        XCTAssertEqual(storageManager.themeSettings.colorSchemeMode, .dark)
        XCTAssertEqual(storageManager.themeSettings.typographyScale, .large)
    }
    
    func testMergeNewShortcutsFromServer() throws {
        let initialCount = storageManager.shortcuts.count
        
        // Create server-only shortcuts
        let serverShortcut1 = AppShortcut(label: "Server1", urlString: "https://server1.com")
        let serverShortcut2 = AppShortcut(label: "Server2", urlString: "https://server2.com")
        
        storageManager.mergeServerData(shortcuts: [serverShortcut1, serverShortcut2], themeSettings: nil)
        
        XCTAssertEqual(storageManager.shortcuts.count, initialCount + 2)
        XCTAssertTrue(storageManager.shortcuts.contains { $0.id == serverShortcut1.id })
        XCTAssertTrue(storageManager.shortcuts.contains { $0.id == serverShortcut2.id })
    }
    
    // MARK: - Reset Tests
    
    func testResetToDefaults() throws {
        // Modify data
        let customShortcut = AppShortcut(label: "Custom", urlString: "https://custom.com")
        storageManager.addShortcut(customShortcut)
        
        var customTheme = ThemeSettings()
        customTheme.colorSchemeMode = .dark
        storageManager.updateTheme(customTheme)
        
        storageManager.hasSeenOnboarding = true
        
        // Reset
        storageManager.resetToDefaults()
        
        // Verify reset
        XCTAssertEqual(storageManager.shortcuts.count, AppShortcut.defaultShortcuts.count)
        XCTAssertEqual(storageManager.themeSettings.colorSchemeMode, .system)
        XCTAssertFalse(storageManager.hasSeenOnboarding)
        XCTAssertEqual(storageManager.lastSyncTimestamp, 0)
    }
    
    // MARK: - Performance Tests
    
    func testShortcutMergingPerformance() throws {
        // Create a large number of shortcuts
        var shortcuts: [AppShortcut] = []
        for i in 0..<1000 {
            shortcuts.append(AppShortcut(label: "Shortcut \(i)", urlString: "https://example\(i).com"))
        }
        
        measure {
            storageManager.mergeServerData(shortcuts: shortcuts, themeSettings: nil)
        }
    }
}
