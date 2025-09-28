import Foundation

struct AppConfig {
    static let shared = AppConfig()
    
    private init() {}
    
    var supabaseURL: String {
        guard let url = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
              !url.isEmpty,
              url != "YOUR_SUPABASE_URL_HERE" else {
            fatalError("SUPABASE_URL not configured in Info.plist")
        }
        return url
    }
    
    var supabaseAnonKey: String {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String,
              !key.isEmpty,
              key != "YOUR_SUPABASE_ANON_KEY_HERE" else {
            fatalError("SUPABASE_ANON_KEY not configured in Info.plist")
        }
        return key
    }
    
    var appGroupID: String {
        guard let groupID = Bundle.main.object(forInfoDictionaryKey: "APP_GROUP_ID") as? String,
              !groupID.isEmpty else {
            fatalError("APP_GROUP_ID not configured in Info.plist")
        }
        return groupID
    }
    
    static let productIdentifiers = [
        "com.dummi.app.premium_monthly",
        "com.dummi.app.premium_yearly",
        "com.dummi.app.premium_lifetime"
    ]
    
    static let maxShortcuts = 20
    static let maxWidgetShortcuts = 6
    static let syncDebounceInterval: TimeInterval = 2.0
    static let backgroundRefreshInterval: TimeInterval = 300
}
