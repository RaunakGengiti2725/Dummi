import WidgetKit
import SwiftUI
import AppIntents

struct DummiWidget: Widget {
    let kind: String = "DummiWidget"
    
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationIntent.self, provider: Provider()) { entry in
            DummiWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Dummi")
        .description("Quick access to your shortcuts")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), shortcuts: [], themeSettings: ThemeSettings())
    }
    
    func snapshot(for configuration: ConfigurationIntent, in context: Context) async -> SimpleEntry {
        let widgetData = loadWidgetData()
        return SimpleEntry(
            date: Date(),
            shortcuts: widgetData?.shortcuts ?? [],
            themeSettings: widgetData?.themeSettings ?? ThemeSettings()
        )
    }
    
    func timeline(for configuration: ConfigurationIntent, in context: Context) async -> Timeline<SimpleEntry> {
        let widgetData = loadWidgetData()
        let entry = SimpleEntry(
            date: Date(),
            shortcuts: widgetData?.shortcuts ?? [],
            themeSettings: widgetData?.themeSettings ?? ThemeSettings()
        )
        
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        return Timeline(entries: [entry], policy: .after(nextUpdate))
    }
    
    private func loadWidgetData() -> WidgetData? {
        guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.dummi.app") else {
            return nil
        }
        
        let widgetDataURL = containerURL.appendingPathComponent("widget_data.json")
        
        guard let data = try? Data(contentsOf: widgetDataURL) else {
            return nil
        }
        
        return try? JSONDecoder().decode(WidgetData.self, from: data)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let shortcuts: [AppShortcut]
    let themeSettings: ThemeSettings
}

struct DummiWidgetEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var family
    
    private var displayShortcuts: [AppShortcut] {
        let enabledShortcuts = entry.shortcuts.filter(\.isEnabled)
        let maxCount = maxShortcutsForFamily
        return Array(enabledShortcuts.prefix(maxCount))
    }
    
    private var maxShortcutsForFamily: Int {
        switch family {
        case .systemSmall:
            return 3
        case .systemMedium:
            return 4
        case .systemLarge:
            return 6
        default:
            return 6
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 6 : 8) {
            ForEach(displayShortcuts) { shortcut in
                Button(intent: OpenShortcutIntent(shortcut: shortcut)) {
                    HStack {
                        Text(displayText(for: shortcut))
                            .font(.system(
                                size: fontSize,
                                weight: entry.themeSettings.typographyWeight.fontWeight
                            ))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        Spacer()
                    }
                }
                .buttonStyle(PlainButtonStyle())
            }
            
            if displayShortcuts.isEmpty {
                Text("no shortcuts")
                    .font(.system(size: fontSize, weight: .regular))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            Spacer()
        }
        .padding(family == .systemSmall ? 12 : 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    
    private var fontSize: CGFloat {
        let baseSize = entry.themeSettings.typographyScale.fontSize
        switch family {
        case .systemSmall:
            return baseSize * 0.8
        case .systemMedium:
            return baseSize * 0.9
        case .systemLarge:
            return baseSize
        default:
            return baseSize
        }
    }
    
    private func displayText(for shortcut: AppShortcut) -> String {
        entry.themeSettings.forceLowercase ? shortcut.label.lowercased() : shortcut.label
    }
}

struct ConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Configuration"
    static var description = IntentDescription("Configure your Dummi widget.")
}

struct OpenShortcutIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Shortcut"
    static var description = IntentDescription("Opens a shortcut from Dummi.")
    static var openAppWhenRun: Bool = false
    
    @Parameter(title: "Shortcut")
    var shortcut: AppShortcut
    
    init() {}
    
    init(shortcut: AppShortcut) {
        self.shortcut = shortcut
    }
    
    func perform() async throws -> some IntentResult {
        guard let url = shortcut.url else {
            throw OpenShortcutError.invalidURL
        }
        
        await UIApplication.shared.open(url)
        return .result()
    }
}

enum OpenShortcutError: Error, LocalizedError {
    case invalidURL
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL for shortcut"
        }
    }
}

extension AppShortcut: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Shortcut"
    static var defaultQuery = AppShortcutQuery()
    
    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(label)")
    }
}

struct AppShortcutQuery: EntityQuery {
    func entities(for identifiers: [AppShortcut.ID]) async throws -> [AppShortcut] {
        return []
    }
    
    func suggestedEntities() async throws -> [AppShortcut] {
        return []
    }
    
    func defaultResult() async -> AppShortcut? {
        return nil
    }
}

#Preview(as: .systemSmall) {
    DummiWidget()
} timeline: {
    SimpleEntry(
        date: .now,
        shortcuts: [
            AppShortcut(label: "messages", urlString: "sms:", sortIndex: 0),
            AppShortcut(label: "photos", urlString: "photos-redirect://", sortIndex: 1),
            AppShortcut(label: "safari", urlString: "http://", sortIndex: 2)
        ],
        themeSettings: ThemeSettings()
    )
}
