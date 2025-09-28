import SwiftUI

@main
struct DummiApp: App {
    @StateObject private var storageManager = StorageManager.shared
    @StateObject private var authManager = AuthManager.shared
    @StateObject private var purchaseManager = PurchaseManager.shared
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(storageManager)
                .environmentObject(authManager)
                .environmentObject(purchaseManager)
                .onOpenURL { url in
                    handleDeepLink(url)
                }
                .task {
                    await handleAppLaunch()
                }
        }
    }
    
    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "dummi" else { return }
        
        if url.host == "auth" && url.path == "/callback" {
            // Handle magic link authentication callback
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let queryItems = components.queryItems {
                
                for item in queryItems {
                    if item.name == "token", let token = item.value {
                        // Handle OTP token from magic link
                        Task {
                            // This would need to be handled by the auth manager
                            // For now, we'll just log it
                            print("Received auth token: \(token)")
                        }
                    }
                }
            }
        }
    }
    
    private func handleAppLaunch() async {
        // Perform any necessary startup tasks
        if authManager.isAuthenticated {
            await authManager.syncData()
        }
    }
}
