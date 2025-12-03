import SwiftUI
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

// MARK: - LibraryManagementApp
// Ana uygulama sınıfı - Firebase konfigürasyonu ve başlatma işlemleri
@main
struct LibraryManagementApp: App {
    
    // MARK: - Properties
    @StateObject private var authService = AuthenticationService.shared
    @StateObject private var networkManager = NetworkManager.shared
    @StateObject private var firebaseService = FirebaseService.shared
    
    // MARK: - Init
    init() {
        // Firebase konfigürasyonu
        configureFirebase()
        
        // Debug için
        print("📱 Kütüphane Yönetim Uygulaması başlatıldı")
    }
    
    // MARK: - Body
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .environmentObject(networkManager)
                .environmentObject(firebaseService)
                
        }
    }
    
    // MARK: - Firebase Configuration
    private func configureFirebase() {
        // Firebase yapılandırması
        FirebaseApp.configure()
        
        // Firestore ayarları
        let settings = FirestoreSettings()
        
        // Yeni Firebase sürümü için güncellenmiş ayarlar
        if #available(iOS 13.0, *) {
            settings.cacheSettings = PersistentCacheSettings(sizeBytes: 100 * 1024 * 1024 as NSNumber) // 100MB cache
        } else {
            // iOS 13 altı için fallback
#if compiler(>=5.7)
            settings.cacheSizeBytes = 100 * 1024 * 1024
#endif
        }
        
        Firestore.firestore().settings = settings
        
        // Auth persistence ayarları
        do {
            try Auth.auth().useUserAccessGroup(nil)
        } catch {
            print("⚠️ Auth user access group ayarlanamadı: \(error)")
        }
        
        print("🔥 Firebase başarıyla yapılandırıldı")
    }
}
