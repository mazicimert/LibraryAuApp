//
//  MainTabView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 18.09.2025.
//


import SwiftUI
import Combine

// MARK: - MainTabView
// Ana sekme görünümü (giriş yapan kullanıcılar için)
struct MainTabView: View {
    @EnvironmentObject var authService: AuthenticationService
    @EnvironmentObject var networkManager: NetworkManager
    
    @StateObject private var adminViewModel = AdminViewModel()
    @State private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Init
    init() {
        let appearance = UITabBarAppearance()
        
        appearance.backgroundEffect = UIBlurEffect(style: .systemChromeMaterial)
        
      
        appearance.backgroundColor = UIColor.black.withAlphaComponent(0.3)
        
        appearance.shadowColor = UIColor.white.withAlphaComponent(0.1)
        
        appearance.stackedLayoutAppearance.normal.iconColor = UIColor.systemGray2
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.systemGray2]
        
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
    
    var body: some View {
        TabView {
            // Kitaplar sekmesi
            BookListView()
                .tabItem {
                    Image(systemName: "books.vertical")
                    Text("Kitaplar")
                }
            
            // Öğrenciler sekmesi
            StudentListView()
                .tabItem {
                    Image(systemName: "person.3")
                    Text("Öğrenciler")
                }
            
            // Ödünç işlemleri sekmesi
            BorrowedBooksView()
                .tabItem {
                    Image(systemName: "book")
                    Text("Ödünçler")
                }
            
            // Admin yönetimi (sadece süper admin için)
            if authService.isSuperAdmin {
                AdminManagementView(viewModel: adminViewModel)
                    .tabItem {
                        Image(systemName: "person.badge.key")
                        Text("Adminler")
                    }
                    .badge(adminViewModel.pendingAdminCount > 0 ? adminViewModel.pendingAdminCount : 0)
            }
            
            // Profil/Ayarlar sekmesi
            ProfileView()
                .tabItem {
                    Image(systemName: "person.circle")
                    Text("Profil")
                }
            
            
        }
        .accentColor(.ankaraBlue)
        .onAppear {
            checkAndLoadInitialData()
            
            // Eğer kullanıcı zaten giriş yapmış bir süper admin ise dinlemeyi başlat
            if authService.isSuperAdmin {
                adminViewModel.startListeningToPendingAdmins()
            }
        }
        // Auth durumu değişirse dinleyiciyi tetiklemek için
        .onChange(of: authService.currentUser) {
            if authService.isSuperAdmin {
                adminViewModel.startListeningToPendingAdmins()
            }
        }
    }
    
    // MARK: - Initial Data Loading
    private func checkAndLoadInitialData() {
        let hasLoadedData = UserDefaults.standard.bool(forKey: "hasLoadedInitialData")
        
        guard !hasLoadedData, networkManager.isOnline else {
            print("📊 Veri yükleme atlandı - hasLoadedData: \(hasLoadedData), online: \(networkManager.isOnline)")
            return
        }
        
        print("🔍 Firebase'de kitap kontrolü yapılıyor...")
        
        FirebaseService.shared.fetchBookTemplates()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        print("❌ Kitap kontrolü hatası: \(error.localizedDescription)")
                    }
                },
                receiveValue: { books in
                    if books.isEmpty {
                        print("📚 Database boş, JSON'dan kitaplar yükleniyor...")
                        loadBooksFromJSON()
                    } else {
                        print("✅ Database'de \(books.count) kitap mevcut")
                        UserDefaults.standard.set(true, forKey: "hasLoadedInitialData")
                    }
                }
            )
            .store(in: &cancellables)
    }
    
    private func loadBooksFromJSON() {
        FirebaseService.shared.loadBooksFromJSON()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        print("❌ JSON yükleme hatası: \(error.localizedDescription)")
                    }
                },
                receiveValue: { _ in
                    print("✅ Kitaplar JSON'dan başarıyla yüklendi")
                    UserDefaults.standard.set(true, forKey: "hasLoadedInitialData")
                    
                    // İlk kurulum ayarlarını güncelle
                    FirebaseService.shared.completeFirstLaunchSetup()
                        .sink(
                            receiveCompletion: { _ in },
                            receiveValue: { _ in
                                print("✅ İlk kurulum tamamlandı")
                            }
                        )
                        .store(in: &cancellables)
                }
            )
            .store(in: &cancellables)
    }
    
    
}

// MARK: - Preview
#Preview {
    MainTabView()
        .environmentObject(AuthenticationService.shared)
        .environmentObject(NetworkManager.shared)
}

// MARK: - Preview with Super Admin
#Preview("Süper Admin") {
    // Mocked auth service for preview
    let mockAuthService = AuthenticationService.shared
    // mockAuthService.isSuperAdmin = true // Bunu unutma sonrasında
    
    return MainTabView()
        .environmentObject(mockAuthService)
        .environmentObject(NetworkManager.shared)
}
