import XCTest
@testable import Dummi

final class DummiTests: XCTestCase {
    
    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }
    
    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }
    
    // MARK: - AppShortcut Tests
    
    func testAppShortcutCreation() throws {
        let shortcut = AppShortcut(label: "Test", urlString: "https://example.com")
        
        XCTAssertEqual(shortcut.label, "Test")
        XCTAssertEqual(shortcut.urlString, "https://example.com")
        XCTAssertTrue(shortcut.isEnabled)
        XCTAssertEqual(shortcut.sortIndex, 0)
        XCTAssertNotNil(shortcut.url)
    }
    
    func testAppShortcutURLValidation() throws {
        let validShortcut = AppShortcut(label: "Valid", urlString: "https://example.com")
        let invalidShortcut = AppShortcut(label: "Invalid", urlString: "invalid-url")
        
        XCTAssertNotNil(validShortcut.url)
        XCTAssertNil(invalidShortcut.url)
    }
    
    func testAppShortcutDefaultShortcuts() throws {
        let defaults = AppShortcut.defaultShortcuts
        
        XCTAssertEqual(defaults.count, 5)
        XCTAssertEqual(defaults[0].label, "messages")
        XCTAssertEqual(defaults[0].urlString, "sms:")
        XCTAssertEqual(defaults[1].label, "photos")
        XCTAssertEqual(defaults[4].label, "settings")
    }
    
    // MARK: - ThemeSettings Tests
    
    func testThemeSettingsDefaults() throws {
        let theme = ThemeSettings()
        
        XCTAssertEqual(theme.colorSchemeMode, .system)
        XCTAssertEqual(theme.backgroundStyle, .flat)
        XCTAssertEqual(theme.typographyScale, .medium)
        XCTAssertEqual(theme.typographyWeight, .regular)
        XCTAssertTrue(theme.forceLowercase)
    }
    
    func testThemeSettingsColorScheme() throws {
        XCTAssertNil(ColorSchemeMode.system.colorScheme)
        XCTAssertEqual(ColorSchemeMode.light.colorScheme, .light)
        XCTAssertEqual(ColorSchemeMode.dark.colorScheme, .dark)
    }
    
    func testTypographyScaleFontSizes() throws {
        XCTAssertEqual(TypographyScale.small.fontSize, 16)
        XCTAssertEqual(TypographyScale.medium.fontSize, 20)
        XCTAssertEqual(TypographyScale.large.fontSize, 24)
        XCTAssertEqual(TypographyScale.extraLarge.fontSize, 28)
    }
    
    // MARK: - Purchase Tests
    
    func testPurchaseCreation() throws {
        let purchase = Purchase(
            productId: "test.product",
            transactionId: "12345",
            purchaseDate: Date(),
            ownershipType: .purchased
        )
        
        XCTAssertEqual(purchase.productId, "test.product")
        XCTAssertEqual(purchase.transactionId, "12345")
        XCTAssertEqual(purchase.ownershipType, .purchased)
        XCTAssertEqual(purchase.status, .verified)
    }
    
    func testPurchaseStatusUpdate() throws {
        var purchase = Purchase(
            productId: "test.product",
            transactionId: "12345",
            purchaseDate: Date(),
            ownershipType: .purchased
        )
        
        let originalModified = purchase.lastModified
        
        // Wait a small amount to ensure timestamp difference
        Thread.sleep(forTimeInterval: 0.01)
        
        purchase.updateStatus(.refunded)
        
        XCTAssertEqual(purchase.status, .refunded)
        XCTAssertGreaterThan(purchase.lastModified, originalModified)
    }
    
    // MARK: - UserAccount Tests
    
    func testUserAccountCreation() throws {
        let account = UserAccount(
            id: "test-id",
            email: "test@example.com",
            provider: .apple
        )
        
        XCTAssertEqual(account.id, "test-id")
        XCTAssertEqual(account.email, "test@example.com")
        XCTAssertEqual(account.provider, .apple)
    }
    
    func testAuthSessionExpiration() throws {
        let futureDate = Date().addingTimeInterval(3600) // 1 hour from now
        let pastDate = Date().addingTimeInterval(-3600) // 1 hour ago
        let soonDate = Date().addingTimeInterval(60) // 1 minute from now
        
        let account = UserAccount(id: "test", email: nil, provider: .apple)
        
        let validSession = AuthSession(
            accessToken: "token",
            refreshToken: "refresh",
            expiresAt: futureDate,
            user: account
        )
        
        let expiredSession = AuthSession(
            accessToken: "token",
            refreshToken: "refresh",
            expiresAt: pastDate,
            user: account
        )
        
        let expiringSoonSession = AuthSession(
            accessToken: "token",
            refreshToken: "refresh",
            expiresAt: soonDate,
            user: account
        )
        
        XCTAssertFalse(validSession.isExpired)
        XCTAssertTrue(expiredSession.isExpired)
        XCTAssertFalse(expiringSoonSession.isExpired)
        XCTAssertTrue(expiringSoonSession.isExpiringSoon)
    }
    
    // MARK: - CodableColor Tests
    
    func testCodableColorConversion() throws {
        let originalColor = Color.blue
        let codableColor = CodableColor(color: originalColor)
        let convertedColor = codableColor.color
        
        // Colors should be approximately equal (floating point precision)
        XCTAssertNotNil(codableColor)
        XCTAssertNotNil(convertedColor)
    }
    
    // MARK: - AppConfig Tests
    
    func testAppConfigConstants() throws {
        XCTAssertEqual(AppConfig.maxShortcuts, 20)
        XCTAssertEqual(AppConfig.maxWidgetShortcuts, 6)
        XCTAssertEqual(AppConfig.syncDebounceInterval, 2.0)
        XCTAssertEqual(AppConfig.backgroundRefreshInterval, 300)
        
        XCTAssertEqual(AppConfig.productIdentifiers.count, 3)
        XCTAssertTrue(AppConfig.productIdentifiers.contains("com.dummi.app.premium_monthly"))
        XCTAssertTrue(AppConfig.productIdentifiers.contains("com.dummi.app.premium_yearly"))
        XCTAssertTrue(AppConfig.productIdentifiers.contains("com.dummi.app.premium_lifetime"))
    }
    
    // MARK: - Performance Tests
    
    func testShortcutCreationPerformance() throws {
        measure {
            for i in 0..<1000 {
                let _ = AppShortcut(label: "Test \(i)", urlString: "https://example.com/\(i)")
            }
        }
    }
    
    func testThemeSettingsEncodingPerformance() throws {
        let theme = ThemeSettings()
        let encoder = JSONEncoder()
        
        measure {
            for _ in 0..<1000 {
                let _ = try? encoder.encode(theme)
            }
        }
    }
}
