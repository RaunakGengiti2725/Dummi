import SwiftUI

struct ContentView: View {
    @StateObject private var storageManager = StorageManager.shared
    @StateObject private var authManager = AuthManager.shared
    
    var body: some View {
        HomeView()
            .environmentObject(storageManager)
            .environmentObject(authManager)
    }
}

#Preview {
    ContentView()
        .environmentObject(StorageManager.shared)
        .environmentObject(AuthManager.shared)
}
