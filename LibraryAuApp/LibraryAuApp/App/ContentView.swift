//
//  ContentView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 10.09.2025.
//

import SwiftUI

// MARK: - ContentView
// Ana içerik view - Auth durumuna göre ekranları gösterir
struct ContentView: View {
    
    // MARK: - Environment Objects
    @EnvironmentObject var authService: AuthenticationService
    @EnvironmentObject var networkManager: NetworkManager
    
    @State private var showSplash = true
    @State private var splashOpacity: Double = 1.0
    
    // Debug vs Production splash süresi
#if DEBUG
    private let splashDuration: Double = 2.5
#else
    private let splashDuration: Double = 2.5
#endif
    
    // MARK: - Body
    var body: some View {
        ZStack {
            // Ana içerik
            currentView
                .opacity(showSplash ? 0 : 1)
            
            
            // Splash Screen
            if showSplash {
                SplashView()
                    .opacity(splashOpacity)
                    .zIndex(1)
            }
        }
        .onAppear {
            handleSplashDismiss()
            checkFirstLaunch()
        }
        .overlay(
            // Network status göstergesi
            NetworkStatusBanner()
        )
    }
    
    
    @ViewBuilder
    private var currentView: some View {
        switch authService.authState {
        case .idle, .loading:
            LoadingView()
            
        case .signedOut:
            LoginView()
            
        case .pendingApproval:
            PendingApprovalView()
            
        case .signedIn:
            if authService.isApprovedAdmin {
                MainTabView()
            } else {
                PendingApprovalView()
            }
            
        case .error(let message):
            ErrorView(message: message) {
                Task {
                    await MainActor.run {
                        authService.authState = .signedOut
                    }
                }
            }
        }
    }
    
    // MARK: - Splash Handler
    private func handleSplashDismiss() {
        DispatchQueue.main.asyncAfter(deadline: .now() + splashDuration) {
            // Fade out animasyonu
            withAnimation(.easeOut(duration: 0.5)) {
                splashOpacity = 0
            }
            
            // Animasyon sonrası tamamen kaldır
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                showSplash = false
            }
        }
    }
    
    private func checkFirstLaunch() {
        let hasLaunchedBefore = UserDefaults.standard.bool(forKey: "hasLaunchedBefore")
        
        if !hasLaunchedBefore {
            UserDefaults.standard.set(true, forKey: "hasLaunchedBefore")
            print("🚀 İlk kurulum - Hoş geldiniz!")
        }
    }
    
    
}


// MARK: - Preview
#Preview {
    ContentView()
        .environmentObject(AuthenticationService.shared)
        .environmentObject(NetworkManager.shared)
}
