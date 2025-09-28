import SwiftUI
import Foundation

enum ColorSchemeMode: String, CaseIterable, Codable {
    case system = "system"
    case light = "light"
    case dark = "dark"
    
    var displayName: String {
        switch self {
        case .system: return "system"
        case .light: return "light"
        case .dark: return "dark"
        }
    }
    
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum BackgroundStyle: String, CaseIterable, Codable {
    case flat = "flat"
    case gradient = "gradient"
    case blur = "blur"
    
    var displayName: String {
        switch self {
        case .flat: return "flat"
        case .gradient: return "gradient"
        case .blur: return "blur"
        }
    }
}

enum TypographyScale: String, CaseIterable, Codable {
    case small = "small"
    case medium = "medium"
    case large = "large"
    case extraLarge = "extraLarge"
    
    var displayName: String {
        switch self {
        case .small: return "small"
        case .medium: return "medium"
        case .large: return "large"
        case .extraLarge: return "extra large"
        }
    }
    
    var fontSize: CGFloat {
        switch self {
        case .small: return 16
        case .medium: return 20
        case .large: return 24
        case .extraLarge: return 28
        }
    }
}

enum TypographyWeight: String, CaseIterable, Codable {
    case light = "light"
    case regular = "regular"
    case medium = "medium"
    case semibold = "semibold"
    case bold = "bold"
    
    var displayName: String {
        switch self {
        case .light: return "light"
        case .regular: return "regular"
        case .medium: return "medium"
        case .semibold: return "semibold"
        case .bold: return "bold"
        }
    }
    
    var fontWeight: Font.Weight {
        switch self {
        case .light: return .light
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        }
    }
}

struct ThemeSettings: Codable, Equatable {
    var colorSchemeMode: ColorSchemeMode
    var accentColor: CodableColor
    var backgroundStyle: BackgroundStyle
    var typographyScale: TypographyScale
    var typographyWeight: TypographyWeight
    var forceLowercase: Bool
    var lastModified: Date
    
    init(
        colorSchemeMode: ColorSchemeMode = .system,
        accentColor: Color = .blue,
        backgroundStyle: BackgroundStyle = .flat,
        typographyScale: TypographyScale = .medium,
        typographyWeight: TypographyWeight = .regular,
        forceLowercase: Bool = true
    ) {
        self.colorSchemeMode = colorSchemeMode
        self.accentColor = CodableColor(color: accentColor)
        self.backgroundStyle = backgroundStyle
        self.typographyScale = typographyScale
        self.typographyWeight = typographyWeight
        self.forceLowercase = forceLowercase
        self.lastModified = Date()
    }
    
    mutating func updateModified() {
        lastModified = Date()
    }
}

struct CodableColor: Codable, Equatable {
    let red: Double
    let green: Double
    let blue: Double
    let alpha: Double
    
    init(color: Color) {
        let uiColor = UIColor(color)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        
        uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        
        self.red = Double(red)
        self.green = Double(green)
        self.blue = Double(blue)
        self.alpha = Double(alpha)
    }
    
    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
