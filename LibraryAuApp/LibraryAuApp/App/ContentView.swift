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
    
    // MARK: - State
    @State private var isFirstLaunch = true
    @State private var showSplash = true
    
    // MARK: - Body
    var body: some View {
        ZStack {
            currentView
            
            // Splash Screen
            if showSplash {
                SplashView()
                    .zIndex(1)
            }
        }
        .onAppear {
            handleAppLaunch()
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
            // SADECE kritik sistem hataları için ErrorView göster
            // Giriş/kayıt hataları ViewModel'de alert ile gösterilir
            ErrorView(message: message) {
                // Hata durumunda auth state'i sıfırla
                Task {
                    await MainActor.run {
                        // Auth state'i signedOut'a çek
                        authService.authState = .signedOut
                    }
                }
            }
        }
    }
    
    // MARK: - App Launch Handler
    private func handleAppLaunch() {
        // Splash screen'i göster
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeInOut(duration: 0.5)) {
                showSplash = false
            }
        }
        
        // İlk kurulum kontrolü
        checkFirstLaunch()
    }
    
    private func checkFirstLaunch() {
        let hasLaunchedBefore = UserDefaults.standard.bool(forKey: "hasLaunchedBefore")
        
        if !hasLaunchedBefore {
            isFirstLaunch = true
            UserDefaults.standard.set(true, forKey: "hasLaunchedBefore")
            
            // İlk kurulum işlemlerini başlat
            performFirstLaunchSetup()
        }
    }
    
    private func performFirstLaunchSetup() {
        print("🚀 İlk kurulum işlemleri başlatıldı")
        // Gerçek veri yükleme MainTabView'da yapılacak
        // Bu fonksiyon sadece log için kalabilir
    }
}


// MARK: - Preview
#Preview {
    ContentView()
        .environmentObject(AuthenticationService.shared)
        .environmentObject(NetworkManager.shared)
}
