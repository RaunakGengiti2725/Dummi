import SwiftUI

struct AccountView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var authManager = AuthManager.shared
    @StateObject private var storageManager = StorageManager.shared
    @State private var emailText = ""
    @State private var otpText = ""
    @State private var showingOTPField = false
    @State private var showingDeleteConfirmation = false
    @State private var showingSignOutConfirmation = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if authManager.isAuthenticated {
                    signedInView
                } else {
                    signInView
                }
            }
            .navigationTitle("account")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("done") {
                        dismiss()
                    }
                }
            }
            .alert("Sign Out", isPresented: $showingSignOutConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    Task {
                        await authManager.signOut()
                    }
                }
            } message: {
                Text("Are you sure you want to sign out? Your data will remain synced.")
            }
            .alert("Delete Account", isPresented: $showingDeleteConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    Task {
                        await authManager.deleteAccount()
                    }
                }
            } message: {
                Text("This will permanently delete your account and all synced data. This action cannot be undone.")
            }
        }
        .preferredColorScheme(storageManager.themeSettings.colorSchemeMode.colorScheme)
        .accentColor(storageManager.themeSettings.accentColor.color)
    }
    
    private var signInView: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 16) {
                    Image(systemName: "person.circle")
                        .font(.system(size: 60))
                        .foregroundColor(storageManager.themeSettings.accentColor.color)
                    
                    VStack(spacing: 8) {
                        Text("sign in to sync")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("sync your shortcuts and purchases across all your devices")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.top, 40)
                
                VStack(spacing: 16) {
                    Button(action: {
                        Task {
                            await authManager.signInWithApple()
                        }
                    }) {
                        HStack {
                            Image(systemName: "applelogo")
                                .font(.system(size: 18, weight: .medium))
                            
                            Text("sign in with apple")
                                .font(.system(size: 16, weight: .medium))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color.black)
                        .cornerRadius(12)
                    }
                    .disabled(authManager.isLoading)
                    
                    Text("or")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    
                    emailSignInSection
                }
                
                if let error = authManager.lastError {
                    Text(error.localizedDescription)
                        .foregroundColor(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                Spacer()
            }
            .padding(.horizontal, 24)
        }
    }
    
    private var emailSignInSection: some View {
        VStack(spacing: 12) {
            if !showingOTPField {
                VStack(spacing: 12) {
                    TextField("email address", text: $emailText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    Button(action: {
                        Task {
                            await authManager.signInWithEmail(emailText)
                            showingOTPField = true
                        }
                    }) {
                        HStack {
                            if authManager.isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .tint(.white)
                            }
                            
                            Text("send magic link")
                                .font(.system(size: 16, weight: .medium))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(storageManager.themeSettings.accentColor.color)
                        .cornerRadius(12)
                    }
                    .disabled(emailText.isEmpty || authManager.isLoading)
                }
            } else {
                VStack(spacing: 12) {
                    Text("check your email for a verification code")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    TextField("verification code", text: $otpText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.numberPad)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    Button(action: {
                        Task {
                            await authManager.verifyEmailOTP(email: emailText, token: otpText)
                        }
                    }) {
                        HStack {
                            if authManager.isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .tint(.white)
                            }
                            
                            Text("verify")
                                .font(.system(size: 16, weight: .medium))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(storageManager.themeSettings.accentColor.color)
                        .cornerRadius(12)
                    }
                    .disabled(otpText.isEmpty || authManager.isLoading)
                    
                    Button("try different email") {
                        showingOTPField = false
                        emailText = ""
                        otpText = ""
                    }
                    .font(.caption)
                    .foregroundColor(storageManager.themeSettings.accentColor.color)
                }
            }
        }
    }
    
    private var signedInView: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 16) {
                    Image(systemName: "person.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(storageManager.themeSettings.accentColor.color)
                    
                    VStack(spacing: 8) {
                        Text("signed in")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        if let user = authManager.currentUser {
                            Text(user.email ?? user.id)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        
                        if let lastSync = authManager.lastSyncTime {
                            Text("last sync: \(lastSync, style: .relative)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.top, 40)
                
                VStack(spacing: 12) {
                    Button(action: {
                        Task {
                            await authManager.syncData()
                        }
                    }) {
                        HStack {
                            if authManager.isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .tint(.white)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                            }
                            
                            Text("sync now")
                                .font(.system(size: 16, weight: .medium))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(storageManager.themeSettings.accentColor.color)
                        .cornerRadius(12)
                    }
                    .disabled(authManager.isLoading)
                    
                    Button("sign out") {
                        showingSignOutConfirmation = true
                    }
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    Button("delete account") {
                        showingDeleteConfirmation = true
                    }
                    .foregroundColor(.red)
                    .font(.caption)
                }
                
                if let error = authManager.lastError {
                    Text(error.localizedDescription)
                        .foregroundColor(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                Spacer()
            }
            .padding(.horizontal, 24)
        }
    }
}

#Preview {
    AccountView()
        .environmentObject(AuthManager.shared)
        .environmentObject(StorageManager.shared)
}
