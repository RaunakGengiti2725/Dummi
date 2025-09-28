import Foundation

struct AppShortcut: Codable, Identifiable, Equatable {
    let id: UUID
    var label: String
    var urlString: String
    var isEnabled: Bool
    var sortIndex: Int
    var lastModified: Date
    
    init(id: UUID = UUID(), label: String, urlString: String, isEnabled: Bool = true, sortIndex: Int = 0) {
        self.id = id
        self.label = label
        self.urlString = urlString
        self.isEnabled = isEnabled
        self.sortIndex = sortIndex
        self.lastModified = Date()
    }
    
    var url: URL? {
        URL(string: urlString)
    }
    
    var isValidURL: Bool {
        guard let url = url else { return false }
        return UIApplication.shared.canOpenURL(url)
    }
    
    static let defaultShortcuts: [AppShortcut] = [
        AppShortcut(label: "messages", urlString: "sms:", sortIndex: 0),
        AppShortcut(label: "photos", urlString: "photos-redirect://", sortIndex: 1),
        AppShortcut(label: "safari", urlString: "http://", sortIndex: 2),
        AppShortcut(label: "notes", urlString: "mobilenotes://", sortIndex: 3),
        AppShortcut(label: "settings", urlString: "App-Prefs:", sortIndex: 4)
    ]
}

extension AppShortcut {
    mutating func updateModified() {
        lastModified = Date()
    }
}
