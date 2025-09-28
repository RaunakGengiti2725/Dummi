# Dummi

A minimal iOS launcher app that makes your phone feel boring on purpose. Built with SwiftUI, featuring optional cloud sync and premium features.

## Features

- **Ultra-minimal home launcher**: Text-only shortcuts with no icons or badges
- **Customizable themes**: Light/dark/system modes, custom accent colors, typography options
- **Widget support**: Up to 6 shortcuts in your home screen widget
- **Cloud sync**: Optional account creation to sync shortcuts and settings across devices
- **Premium features**: StoreKit 2 integration with purchase history tracking
- **Privacy-focused**: All data encrypted, GDPR-compliant account deletion

## Tech Stack

- **iOS 17+** minimum deployment target
- **SwiftUI** for all UI components
- **WidgetKit** for home screen widget
- **AppIntents** for widget interactions
- **StoreKit 2** for in-app purchases
- **Supabase** for authentication and database
- **App Groups** for widget data sharing
- **Keychain** for secure session storage

## Project Structure

```
Dummi/
├── Dummi/                          # Main app target
│   ├── Models/                     # Data models
│   │   ├── AppShortcut.swift
│   │   ├── ThemeSettings.swift
│   │   ├── Purchase.swift
│   │   ├── UserAccount.swift
│   │   └── AppConfig.swift
│   ├── Managers/                   # Business logic
│   │   ├── StorageManager.swift
│   │   ├── SupabaseManager.swift
│   │   ├── AuthManager.swift
│   │   └── PurchaseManager.swift
│   ├── Views/                      # SwiftUI views
│   │   ├── HomeView.swift
│   │   ├── SettingsView.swift
│   │   ├── AccountView.swift
│   │   ├── PurchasesView.swift
│   │   ├── ShortcutsManagerView.swift
│   │   └── ThemeSettingsView.swift
│   ├── DummiApp.swift
│   └── ContentView.swift
├── DummiWidget/                    # Widget extension
│   ├── DummiWidget.swift
│   └── DummiWidgetBundle.swift
├── Database/
│   └── schema.sql                  # Supabase database schema
├── Config.xcconfig                 # Configuration file
└── README.md
```

## Setup Instructions

### 1. Supabase Setup

1. Create a new project at [supabase.com](https://supabase.com)
2. Go to Settings > API to get your project URL and anon key
3. In the SQL Editor, run the contents of `Database/schema.sql`
4. Enable Apple Sign In:
   - Go to Authentication > Providers
   - Enable Apple provider
   - Add your app's bundle identifier

### 2. Xcode Configuration

1. Open `Config.xcconfig` and replace the placeholder values:
   ```
   SUPABASE_URL = https://your-project.supabase.co
   SUPABASE_ANON_KEY = your-anon-key-here
   APP_GROUP_ID = group.com.dummi.app
   ```

2. Add the supabase-swift package:
   - In Xcode, go to File > Add Package Dependencies
   - Enter: `https://github.com/supabase/supabase-swift`
   - Add to both app and widget targets

3. Configure App Groups:
   - Select your app target
   - Go to Signing & Capabilities
   - Add App Groups capability
   - Create group: `group.com.dummi.app`
   - Repeat for widget target

4. Configure Apple Sign In:
   - Add Sign In with Apple capability to app target
   - Ensure your Apple Developer account has Sign In with Apple enabled

### 3. StoreKit Configuration

1. Create products in App Store Connect:
   - `com.dummi.app.premium_monthly`
   - `com.dummi.app.premium_yearly` 
   - `com.dummi.app.premium_lifetime`

2. For local testing, create a `Products.storekit` file:
   - In Xcode: File > New > File > StoreKit Configuration File
   - Add your product identifiers with pricing

### 4. Build and Run

1. Select your development team in project settings
2. Build and run on device (widgets require physical device)
3. Test authentication, purchases, and widget functionality

## Database Schema

The app uses two main tables in Supabase:

### user_settings
- Stores user shortcuts and theme preferences
- JSONB columns for flexible data structure
- Row-level security ensures users only access their data

### user_purchases
- Tracks all purchase transactions
- Supports different ownership types (purchased, family shared, restored)
- Handles transaction status updates (verified, revoked, refunded)

## Privacy & Security

- **Local-first**: App works fully offline, cloud sync is optional
- **Encrypted storage**: Sensitive data stored in Keychain
- **Row-level security**: Database policies prevent unauthorized access
- **GDPR compliance**: Complete account deletion removes all user data
- **No tracking**: No analytics or third-party tracking

## Testing

### Unit Tests
Run the test suite to verify core functionality:
- Settings merge logic
- Purchase record mapping
- URL validation
- Authentication flows

### Manual Testing Checklist
- [ ] Create and manage shortcuts
- [ ] Test URL scheme validation
- [ ] Verify theme customization
- [ ] Test widget updates
- [ ] Sign in with Apple
- [ ] Email magic link authentication
- [ ] Purchase flow with StoreKit
- [ ] Data sync across devices
- [ ] Account deletion

## Architecture Notes

### Data Flow
1. **Local writes** go directly to AppStorage for immediate UI updates
2. **Cloud sync** happens in background with conflict resolution
3. **Widget updates** via shared App Group JSON file
4. **Purchase verification** through StoreKit 2 with Supabase logging

### Conflict Resolution
- Last-write-wins strategy using timestamps
- Local data takes precedence during offline periods
- Server data merged on app foreground/authentication

### Error Handling
- Graceful degradation when offline
- Toast notifications for user-facing errors
- Retry logic with exponential backoff
- Comprehensive error logging

## Contributing

1. Fork the repository
2. Create a feature branch
3. Follow Swift style guidelines
4. Add unit tests for new functionality
5. Update documentation as needed
6. Submit a pull request

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Support

For issues or questions:
1. Check existing GitHub issues
2. Create a new issue with detailed reproduction steps
3. Include device info and iOS version

---

Built with ❤️ using SwiftUI and modern iOS development practices.
