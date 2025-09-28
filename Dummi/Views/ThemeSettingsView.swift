import SwiftUI

struct ThemeSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var storageManager = StorageManager.shared
    @State private var tempThemeSettings: ThemeSettings
    @State private var showingColorPicker = false
    
    init() {
        _tempThemeSettings = State(initialValue: StorageManager.shared.themeSettings)
    }
    
    var body: some View {
        NavigationView {
            Form {
                colorSchemeSection
                
                accentColorSection
                
                backgroundSection
                
                typographySection
                
                previewSection
            }
            .navigationTitle("theme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("save") {
                        storageManager.updateTheme(tempThemeSettings)
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingColorPicker) {
                ColorPickerView(selectedColor: Binding(
                    get: { tempThemeSettings.accentColor.color },
                    set: { tempThemeSettings.accentColor = CodableColor(color: $0) }
                ))
            }
        }
        .preferredColorScheme(tempThemeSettings.colorSchemeMode.colorScheme)
        .accentColor(tempThemeSettings.accentColor.color)
        .onAppear {
            tempThemeSettings = storageManager.themeSettings
        }
    }
    
    private var colorSchemeSection: some View {
        Section("appearance") {
            Picker("color scheme", selection: $tempThemeSettings.colorSchemeMode) {
                ForEach(ColorSchemeMode.allCases, id: \.self) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
        }
    }
    
    private var accentColorSection: some View {
        Section("accent color") {
            Button(action: { showingColorPicker = true }) {
                HStack {
                    Text("accent color")
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Circle()
                        .fill(tempThemeSettings.accentColor.color)
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle()
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
    
    private var backgroundSection: some View {
        Section("background") {
            Picker("background style", selection: $tempThemeSettings.backgroundStyle) {
                ForEach(BackgroundStyle.allCases, id: \.self) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
        }
    }
    
    private var typographySection: some View {
        Section("typography") {
            Picker("text size", selection: $tempThemeSettings.typographyScale) {
                ForEach(TypographyScale.allCases, id: \.self) { scale in
                    Text(scale.displayName).tag(scale)
                }
            }
            
            Picker("text weight", selection: $tempThemeSettings.typographyWeight) {
                ForEach(TypographyWeight.allCases, id: \.self) { weight in
                    Text(weight.displayName).tag(weight)
                }
            }
            
            Toggle("force lowercase", isOn: $tempThemeSettings.forceLowercase)
        }
    }
    
    private var previewSection: some View {
        Section("preview") {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(["messages", "photos", "safari"], id: \.self) { label in
                    Text(tempThemeSettings.forceLowercase ? label.lowercased() : label)
                        .font(.system(
                            size: tempThemeSettings.typographyScale.fontSize,
                            weight: tempThemeSettings.typographyWeight.fontWeight
                        ))
                        .foregroundColor(.primary)
                }
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(backgroundPreview)
            .cornerRadius(8)
        }
    }
    
    @ViewBuilder
    private var backgroundPreview: some View {
        switch tempThemeSettings.backgroundStyle {
        case .flat:
            Color.clear
        case .gradient:
            LinearGradient(
                colors: [
                    tempThemeSettings.accentColor.color.opacity(0.1),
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
}

struct ColorPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedColor: Color
    @StateObject private var storageManager = StorageManager.shared
    
    private let predefinedColors: [Color] = [
        .blue, .purple, .pink, .red, .orange, .yellow, .green, .mint, .teal, .cyan, .indigo, .brown, .gray
    ]
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                ColorPicker("custom color", selection: $selectedColor, supportsOpacity: false)
                    .labelsHidden()
                    .frame(height: 200)
                
                VStack(alignment: .leading, spacing: 16) {
                    Text("presets")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(predefinedColors, id: \.self) { color in
                            Button(action: { selectedColor = color }) {
                                Circle()
                                    .fill(color)
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        Circle()
                                            .stroke(selectedColor == color ? Color.primary : Color.clear, lineWidth: 2)
                                    )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                
                Spacer()
            }
            .padding(20)
            .navigationTitle("choose color")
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
        .accentColor(selectedColor)
    }
}

#Preview {
    ThemeSettingsView()
        .environmentObject(StorageManager.shared)
}
