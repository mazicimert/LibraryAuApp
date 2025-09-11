//
//  NetworkManager.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 11.09.2025.
//

import Foundation
import Network
import Combine


// MARK: - NetworkManager
// Ağ bağlantı durumunu izler ve yönetir
class NetworkManager: ObservableObject {
    
    // MARK: - Singleton
    static let shared = NetworkManager()
    
    // MARK: - Published Properties
    @Published var networkStatus: NetworkStatus = .connected
    @Published var isOnline: Bool = true
    @Published var connectionType: ConnectionType = .unknown
    
    // MARK: - Private Properties
    private let networkMonitor = NWPathMonitor()
    private let networkQueue = DispatchQueue(label: "NetworkMonitor")
    private var lastSyncDate: Date?
    
    // MARK: - Init
    private init() {
        startNetworkMonitoring()
    }
    
    deinit {
        networkMonitor.cancel()
    }
    
    // MARK: - Network Monitoring
    private func startNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.updateNetworkStatus(path: path)
            }
        }
        
        networkMonitor.start(queue: networkQueue)
    }
    
    private func updateNetworkStatus(path: NWPath) {
        let wasOnline = isOnline
        isOnline = path.status == .satisfied
        
        // Bağlantı durumunu güncelle
        if isOnline {
            networkStatus = .connected
            updateConnectionType(path: path)
            
            // Çevrimiçiye geçiş yapıldıysa sync işlemini başlat
            if !wasOnline {
                notifyOnlineTransition()
            }
        } else {
            networkStatus = .disconnected
            connectionType = .unknown
        }
        
        // Debug log
        print("🌐 Ağ durumu: \(networkStatus.description) - \(connectionType.description)")
    }
    
    private func updateConnectionType(path: NWPath) {
        if path.usesInterfaceType(.wifi) {
            connectionType = .wifi
        } else if path.usesInterfaceType(.cellular) {
            connectionType = .cellular
        } else if path.usesInterfaceType(.wiredEthernet) {
            connectionType = .ethernet
        } else {
            connectionType = .unknown
        }
    }
    
    private func notifyOnlineTransition() {
        // Çevrimiçiye geçiş bildirimi
        NotificationCenter.default.post(
            name: .networkDidBecomeOnline,
            object: nil
        )
        
        print("📡 İnternet bağlantısı yeniden kuruldu - Sync başlatılıyor...")
    }
}

// MARK: - Public Methods
extension NetworkManager {
    
    /// Ağ bağlantı durumunu kontrol et
    func checkNetworkStatus() -> Bool {
        return isOnline
    }
    
    /// Son senkronizasyon tarihini güncelle
    func updateLastSyncDate() {
        lastSyncDate = Date()
    }
    
    /// Son senkronizasyon tarihini al
    func getLastSyncDate() -> Date? {
        return lastSyncDate
    }
    
    /// Son senkronizasyon ne kadar süre önce?
    func getTimeSinceLastSync() -> String {
        guard let lastSync = lastSyncDate else {
            return "Hiç senkronize edilmedi"
        }
        
        let timeInterval = Date().timeIntervalSince(lastSync)
        
        if timeInterval < 60 {
            return "Az önce senkronize edildi"
        } else if timeInterval < 3600 {
            let minutes = Int(timeInterval / 60)
            return "\(minutes) dakika önce senkronize edildi"
        } else if timeInterval < 86400 {
            let hours = Int(timeInterval / 3600)
            return "\(hours) saat önce senkronize edildi"
        } else {
            let days = Int(timeInterval / 86400)
            return "\(days) gün önce senkronize edildi"
        }
    }
    
    /// Çevrimdışı kullanım için uyarı mesajı
    func getOfflineMessage(for operation: String) -> String {
        return "\(operation) işlemi internet bağlantısı gerektirir. Lütfen çevrimiçi olduğunuzda tekrar deneyin."
    }
    
    /// Senkronizasyon durumu bilgisi
    var syncStatusInfo: String {
        if isOnline {
            return "🟢 Çevrimiçi - \(getTimeSinceLastSync())"
        } else {
            return "🔴 Çevrimdışı - Sınırlı özellikler kullanılabilir"
        }
    }
}

// MARK: - Connection Type
enum ConnectionType {
    case wifi
    case cellular
    case ethernet
    case unknown
    
    var description: String {
        switch self {
        case .wifi:
            return "WiFi"
        case .cellular:
            return "Mobil Veri"
        case .ethernet:
            return "Kablolu Ağ"
        case .unknown:
            return "Bilinmiyor"
        }
    }
    
    var emoji: String {
        switch self {
        case .wifi:
            return "📶"
        case .cellular:
            return "📱"
        case .ethernet:
            return "🔌"
        case .unknown:
            return "❓"
        }
    }
}

// MARK: - Network Reachability Helper
class NetworkReachability {
    
    /// Belirli bir URL'e erişilebilir mi kontrol et
    /// - Parameter url: Kontrol edilecek URL
    /// - Returns: Publisher ile erişilebilirlik durumu
    static func canReach(url: URL) -> AnyPublisher<Bool, Never> {
        return Future<Bool, Never> { promise in
            var request = URLRequest(url: url)
            request.httpMethod = "HEAD"
            request.timeoutInterval = 5.0
            
            URLSession.shared.dataTask(with: request) { _, response, _ in
                let canReach = (response as? HTTPURLResponse)?.statusCode == 200
                promise(.success(canReach))
            }.resume()
        }
        .eraseToAnyPublisher()
    }
    
    /// Firebase Firestore erişilebilir mi kontrol et
    static func checkFirebaseConnection() -> AnyPublisher<Bool, Never> {
        // Firebase bağlantısını kontrol etmek için basit bir test
        guard let url = URL(string: "https://firestore.googleapis.com") else {
            return Just(false).eraseToAnyPublisher()
        }
        
        return canReach(url: url)
    }
}

// MARK: - Offline Operations Helper
struct OfflineOperationsManager {
    
    // Çevrimdışı desteklenen işlemler
    static let supportedOfflineOperations: Set<String> = [
        "viewBooks",
        "viewStudents",
        "viewBorrowedBooks",
        "searchBooks",
        "viewBookDetails",
        "viewOverdueBooks"
    ]
    
    // Çevrimdışı desteklenmeyen işlemler
    static let onlineOnlyOperations: Set<String> = [
        "addBook",
        "addStudent",
        "borrowBook",
        "returnBook",
        "approveAdmin",
        "deleteBook",
        "deleteStudent",
        "firstTimeDataLoad"
    ]
    
    /// İşlem çevrimdışı destekleniyor mu?
    /// - Parameter operation: İşlem adı
    /// - Returns: Destekleniyorsa true
    static func isOfflineSupported(_ operation: String) -> Bool {
        return supportedOfflineOperations.contains(operation)
    }
    
    /// İşlem çevrimiçi gereksinimi var mı?
    /// - Parameter operation: İşlem adı
    /// - Returns: Çevrimiçi gerekiyorsa true
    static func requiresOnline(_ operation: String) -> Bool {
        return onlineOnlyOperations.contains(operation)
    }
    
    /// Çevrimdışı durum için kullanıcı mesajı
    /// - Parameter operation: İşlem adı
    /// - Returns: Kullanıcı dostu mesaj
    static func getOfflineMessage(for operation: String) -> String {
        switch operation {
        case "addBook":
            return "Yeni kitap eklemek için internet bağlantısı gereklidir."
        case "addStudent":
            return "Yeni öğrenci eklemek için internet bağlantısı gereklidir."
        case "borrowBook":
            return "Kitap ödünç verme işlemi için internet bağlantısı gereklidir."
        case "returnBook":
            return "Kitap iade işlemi için internet bağlantısı gereklidir."
        case "approveAdmin":
            return "Admin onaylama işlemi için internet bağlantısı gereklidir."
        case "deleteBook", "deleteStudent":
            return "Silme işlemleri için internet bağlantısı gereklidir."
        case "firstTimeDataLoad":
            return "İlk veri yükleme işlemi için internet bağlantısı gereklidir."
        default:
            return "Bu işlem için internet bağlantısı gereklidir."
        }
    }
}

// MARK: - NotificationCenter Extensions
extension Notification.Name {
    static let networkDidBecomeOnline = Notification.Name("networkDidBecomeOnline")
    static let networkDidBecomeOffline = Notification.Name("networkDidBecomeOffline")
}
