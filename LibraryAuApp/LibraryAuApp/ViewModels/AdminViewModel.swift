//
//  AdminViewModel.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 28.10.2025.
//

import Foundation
import Combine
import SwiftUI

// MARK: - AdminViewModel
// Admin kullanıcı yönetimi işlemlerini yöneten ViewModel (Sadece Süper Admin için)
@MainActor
class AdminViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var adminUsers: [AdminUser] = []
    @Published var pendingAdmins: [AdminUser] = []
    @Published var approvedAdmins: [AdminUser] = []
    @Published var isLoading = false
    @Published var loadingState: LoadingState = .idle
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    
    // Add admin properties
    @Published var showAddAdminSheet = false
    @Published var newAdminEmail = ""
    @Published var newAdminDisplayName = ""
    @Published var newAdminPassword = ""
    @Published var newAdminIsSuperAdmin = false
    @Published var isAddingAdmin = false
    
    // Süper admin şifre doğrulama
    @Published var superAdminPassword = ""
    @Published var showPasswordVerification = false
    
    // MARK: - Private Properties
    private let firebaseService = FirebaseService.shared
    private let networkManager = NetworkManager.shared
    private let authService = AuthenticationService.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    var canManageAdmins: Bool {
        return authService.isSuperAdmin && networkManager.isOnline
    }
    
    var pendingAdminCount: Int {
        return pendingAdmins.count
    }
    
    var totalAdminCount: Int {
        return adminUsers.count
    }
    
    var isAddAdminFormValid: Bool {
        return !newAdminEmail.trimmed.isEmpty &&
        !newAdminDisplayName.trimmed.isEmpty &&
        !newAdminPassword.trimmed.isEmpty &&
        authService.isValidEmail(newAdminEmail) &&
        newAdminPassword.count >= 6
    }
    
    var hasPendingApprovals: Bool {
        return !pendingAdmins.isEmpty
    }
    
    // MARK: - Init
    init() {
        setupBindings()
        if authService.isSuperAdmin {
            startListeningToPendingAdmins()
            loadAdminUsers()
            
        }
    }
    
    // MARK: - Setup Bindings
    private func setupBindings() {
        // Auth state değişikliklerini dinle
        authService.$currentAdminUser
            .sink { [weak self] adminUser in
                if adminUser?.isSuperAdmin == true {
                    self?.loadAdminUsers()
                }
            }
            .store(in: &cancellables)
        
        // Network durumu değişikliklerini dinle
        networkManager.$isOnline
            .sink { [weak self] isOnline in
                if isOnline && self?.adminUsers.isEmpty == true && self?.authService.isSuperAdmin == true {
                    self?.loadAdminUsers()
                }
            }
            .store(in: &cancellables)
    }
    
    func startListeningToPendingAdmins() {
        guard authService.isSuperAdmin else { return }
        
        firebaseService.listenToPendingAdmins()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        print("Dinleme hatası: \(error.localizedDescription)")
                    }
                },
                receiveValue: { [weak self] admins in
                    self?.pendingAdmins = admins
                    // Eğer admin listesi zaten yüklendiyse, ana listeyi de güncellemek gerekebilir
                    // ancak sadece badge için pendingAdmins yeterlidir.
                }
            )
            .store(in: &cancellables)
    }
}

// MARK: - Data Loading
extension AdminViewModel {
    
    /// Admin kullanıcılarını yükle
    func loadAdminUsers() {
        guard networkManager.isOnline else {
            loadingState = .error("İnternet bağlantısı gereklidir")
            return
        }
        
        guard authService.isSuperAdmin else {
            loadingState = .error("Sadece süper adminler bu bilgileri görüntüleyebilir")
            return
        }
        
        isLoading = true
        loadingState = .loading
        
        // Tüm adminleri ve bekleyen onayları paralel yükle
        let allAdminsPublisher = firebaseService.fetchAdminUsers()
        let pendingAdminsPublisher = firebaseService.fetchPendingAdmins()
        
        Publishers.Zip(allAdminsPublisher, pendingAdminsPublisher)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    
                    if case .failure(let error) = completion {
                        self?.loadingState = .error(error.localizedDescription)
                        self?.showAlert(
                            title: "Yükleme Hatası",
                            message: "Admin bilgileri yüklenirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] (allAdmins, pendingAdmins) in
                    self?.adminUsers = allAdmins
                    self?.pendingAdmins = pendingAdmins
                    self?.approvedAdmins = allAdmins.filter { $0.isApproved }
                    self?.loadingState = .success
                    
                    print("✅ Admin verileri yüklendi: \(allAdmins.count) admin, \(pendingAdmins.count) onay bekliyor")
                }
            )
            .store(in: &cancellables)
    }
    
    /// Admin verilerini yenile
    func refreshAdminUsers() {
        loadAdminUsers()
    }
}

// MARK: - Admin Approval Management
extension AdminViewModel {
    
    /// Admin onaylama işlemi
    func approveAdmin(_ admin: AdminUser) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Onaylama için internet bağlantısı gereklidir")
            return
        }
        
        guard authService.isSuperAdmin else {
            showAlert(title: "Yetki Hatası", message: "Sadece süper adminler onaylama yapabilir")
            return
        }
        
        guard let adminId = admin.id else {
            showAlert(title: "Hata", message: "Admin ID'si bulunamadı")
            return
        }
        
        firebaseService.approveAdmin(adminId: adminId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Onaylama Hatası",
                            message: "Admin onaylanırken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    // Başarılı onaylama
                    self?.loadAdminUsers() // Listeyi yenile
                    self?.showAlert(
                        title: "Onaylama Başarılı",
                        message: "\(admin.displayName) başarıyla onaylandı"
                    )
                    
                    print("✅ Admin onaylandı: \(admin.displayName)")
                }
            )
            .store(in: &cancellables)
    }
    
    
    /// Admin silme işlemini gerçekleştir
    func performRejectAdmin(_ admin: AdminUser) {
        guard let adminId = admin.id else {
            showAlert(title: "Hata", message: "Admin ID'si bulunamadı")
            return
        }
        
        // Firebase Auth'dan da kullanıcıyı silmek gerekebilir
        // Şimdilik sadece Firestore'dan siliyoruz
        firebaseService.deleteAdminUser(adminId: adminId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Silme Hatası",
                            message: "Admin silinirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    // Başarılı silme
                    self?.loadAdminUsers() // Listeyi yenile
                    self?.showAlert(
                        title: "Başvuru Reddedildi",
                        message: "\(admin.displayName) reddedildi ve silindi"
                    )
                    
                    print("✅ Admin reddedildi: \(admin.displayName)")
                }
            )
            .store(in: &cancellables)
    }
    
    /// Toplu onaylama
    func approveAllPendingAdmins() {
        guard !pendingAdmins.isEmpty else {
            showAlert(title: "Onay Bekleyen Yok", message: "Onay bekleyen admin bulunmuyor")
            return
        }
        
        alertTitle = "Toplu Onaylama"
        alertMessage = "\(pendingAdmins.count) admin onaylanacak. Devam etmek istediğinizden emin misiniz?"
        showAlert = true
        
        // Confirmation sonrası toplu onaylama yapılacak
    }
    
    /// Toplu onaylama işlemini gerçekleştir
    func performBulkApproval() {
        let approvalPublishers = pendingAdmins.compactMap { admin -> AnyPublisher<Void, Error>? in
            guard let adminId = admin.id else { return nil }
            return firebaseService.approveAdmin(adminId: adminId)
        }
        
        Publishers.MergeMany(approvalPublishers)
            .collect()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Toplu Onaylama Hatası",
                            message: "Bazı adminler onaylanırken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    let count = self?.pendingAdmins.count ?? 0
                    self?.loadAdminUsers() // Listeyi yenile
                    self?.showAlert(
                        title: "Toplu Onaylama Başarılı",
                        message: "\(count) admin başarıyla onaylandı"
                    )
                }
            )
            .store(in: &cancellables)
    }
}

// MARK: - Add New Admin
extension AdminViewModel {
    
    /// Yeni admin ekleme formunu aç
    func openAddAdminForm() {
        clearAddAdminForm()
        showAddAdminSheet = true
    }
    
    /// Admin ekleme işlemini başlat (şifre doğrulama göster)
    func initiateAddNewAdmin() {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Admin eklemek için internet bağlantısı gereklidir")
            return
        }
        
        guard authService.isSuperAdmin else {
            showAlert(title: "Yetki Hatası", message: "Sadece süper adminler yeni admin ekleyebilir")
            return
        }
        
        guard isAddAdminFormValid else {
            let errors = addAdminFormErrors
            showAlert(title: "Form Hatası", message: errors.joined(separator: "\n"))
            return
        }
        
        // Email benzersizliği kontrolü
        if adminUsers.contains(where: { $0.email == newAdminEmail.trimmed }) {
            showAlert(title: "Email Zaten Kullanımda", message: "Bu e-posta adresi zaten kayıtlı")
            return
        }
        
        // Şifre doğrulama dialogu göster
        superAdminPassword = ""
        showPasswordVerification = true
    }
    
    /// Yeni admin ekle (şifre doğrulandıktan sonra)
    func addNewAdmin() {
        guard !superAdminPassword.isEmpty else {
            showAlert(title: "Şifre Gerekli", message: "Lütfen şifrenizi girin")
            return
        }
        
        isAddingAdmin = true
        
        // AuthenticationService üzerinden admin oluştur (süper admin şifresi ile doğrula)
        authService.createAdminBySuperAdmin(
            email: newAdminEmail.trimmed,
            password: newAdminPassword,
            displayName: newAdminDisplayName.trimmed,
            superAdminPassword: superAdminPassword,
            newAdminIsSuperAdmin: self.newAdminIsSuperAdmin 
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] completion in
                self?.isAddingAdmin = false
                self?.showPasswordVerification = false
                
                if case .failure(let error) = completion {
                    let errorMessage: String
                    if let authError = error as? AuthError {
                        errorMessage = authError.localizedDescription
                    } else {
                        errorMessage = error.localizedDescription
                    }
                    
                    self?.showAlert(
                        title: "Ekleme Hatası",
                        message: errorMessage
                    )
                }
            },
            receiveValue: { [weak self] newAdminId in
                guard let self = self else { return }

                // Başarılı ekleme - yeni admin ID'si alındı
                let adminDisplayName = self.newAdminDisplayName.trimmed
                let adminType = self.newAdminIsSuperAdmin ? "Süper Admin" : "Admin"

                self.clearAddAdminForm()
                self.showAddAdminSheet = false
                
                // Liste güncellenene kadar kısa bir gecikme (Firebase senkronizasyonu için)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.loadAdminUsers() // Listeyi yenile
                    
                    // Alert göster (UI hazır olduktan sonra)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        self.showAlert(
                            title: "Ekleme Başarılı",
                            message: "\(adminDisplayName) (\(adminType)) başarıyla eklendi..."
                        )
                    }
                }
            }
        )
        .store(in: &cancellables)
    }
    
    /// Admin güncelle (rol değişikliği)
    func updateAdminRole(_ admin: AdminUser, isSuperAdmin: Bool) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Güncelleme için internet bağlantısı gereklidir")
            return
        }
        
        guard authService.isSuperAdmin else {
            showAlert(title: "Yetki Hatası", message: "Sadece süper adminler rol değişikliği yapabilir")
            return
        }
        
        let updatedAdmin = admin.withUpdatedRole(isSuperAdmin: isSuperAdmin)

        firebaseService.saveAdminUser(updatedAdmin)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Güncelleme Hatası",
                            message: "Admin rolü güncellenirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    self?.loadAdminUsers() // Listeyi yenile
                    let newRole = isSuperAdmin ? "Süper Admin" : "Admin"
                    self?.showAlert(
                        title: "Rol Güncellendi",
                        message: "\(admin.displayName) artık \(newRole)"
                    )
                }
            )
            .store(in: &cancellables)
    }
}

// MARK: - Form Management
extension AdminViewModel {
    
    /// Yeni admin formunu temizle
    func clearAddAdminForm() {
        newAdminEmail = ""
        newAdminDisplayName = ""
        newAdminPassword = ""
        newAdminIsSuperAdmin = false
        superAdminPassword = ""
    }
    
    /// Form validasyon hatalarını al
    var addAdminFormErrors: [String] {
        var errors: [String] = []
        
        if newAdminDisplayName.trimmed.isEmpty {
            errors.append("Ad soyad boş olamaz")
        }
        
        if !authService.isValidEmail(newAdminEmail) {
            errors.append("Geçerli bir e-posta adresi giriniz")
        }
        
        let passwordValidation = authService.validatePassword(newAdminPassword)
        if !passwordValidation.isValid, let message = passwordValidation.message {
            errors.append(message)
        }
        
        return errors
    }
}

// MARK: - Admin Statistics
extension AdminViewModel {
    
    /// Admin istatistikleri
    var adminStatistics: AdminStatistics {
        let total = adminUsers.count
        let pending = pendingAdmins.count
        let approved = approvedAdmins.count
        let superAdmins = adminUsers.filter { $0.isSuperAdmin }.count
        let regularAdmins = approved - superAdmins
        
        return AdminStatistics(
            total: total,
            pending: pending,
            approved: approved,
            superAdmins: superAdmins,
            regularAdmins: regularAdmins
        )
    }
    
    /// Son eklenen adminler
    func getRecentlyAddedAdmins(limit: Int = 5) -> [AdminUser] {
        return adminUsers
            .sorted { $0.createdAt.dateValue() > $1.createdAt.dateValue() }
            .prefix(limit)
            .map { $0 }
    }
}

// MARK: - Helper Methods
extension AdminViewModel {
    
    /// Alert göster
    private func showAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
    
    /// Loading durumunu kontrol et
    var showLoadingIndicator: Bool {
        return isLoading || loadingState.isLoading
    }
    
    /// Empty state göster mi?
    var showEmptyState: Bool {
        return !isLoading && adminUsers.isEmpty && loadingState != .loading
    }
    
    /// Empty state mesajı
    var emptyStateMessage: String {
        return "Henüz admin kullanıcı eklenmemiş"
    }
    
    /// Onay bekleyen admin bildirimi
    var pendingApprovalNotification: String? {
        guard pendingAdminCount > 0 else { return nil }
        
        if pendingAdminCount == 1 {
            return "1 admin onay bekliyor"
        } else {
            return "\(pendingAdminCount) admin onay bekliyor"
        }
    }
}

// MARK: - Demo/Development Methods
#if DEBUG
extension AdminViewModel {
    
    /// Demo verisi yükle
    func loadDemoData() {
        let demoAdmins = [
            AdminUser(email: "admin1@test.com", displayName: "Test Admin 1", isSuperAdmin: false),
            AdminUser(email: "admin2@test.com", displayName: "Test Admin 2", isSuperAdmin: false),
            AdminUser(email: "superadmin@test.com", displayName: "Süper Admin", isSuperAdmin: true)
        ]
        
        let demoPendingAdmins = [
            AdminUser(email: "pending1@test.com", displayName: "Bekleyen Admin 1", isSuperAdmin: false),
            AdminUser(email: "pending2@test.com", displayName: "Bekleyen Admin 2", isSuperAdmin: false)
        ]
        
        // Onay durumlarını ayarla
        var approvedDemoAdmins = demoAdmins
        for i in 0..<approvedDemoAdmins.count {
            approvedDemoAdmins[i].isApproved = true
        }
        
        self.adminUsers = approvedDemoAdmins
        self.pendingAdmins = demoPendingAdmins
        self.approvedAdmins = approvedDemoAdmins
        self.loadingState = .success
    }
    
    /// Demo form verisi doldur
    func fillDemoForm() {
        newAdminEmail = "newadmin@test.com"
        newAdminDisplayName = "Demo Yeni Admin"
        newAdminPassword = "123456"
        newAdminIsSuperAdmin = false
    }
}
#endif

// MARK: - Supporting Types
struct AdminStatistics {
    let total: Int
    let pending: Int
    let approved: Int
    let superAdmins: Int
    let regularAdmins: Int
    
    var approvalRate: Double {
        guard total > 0 else { return 0 }
        return Double(approved) / Double(total) * 100
    }
    
    var pendingRate: Double {
        guard total > 0 else { return 0 }
        return Double(pending) / Double(total) * 100
    }
    
    var summaryText: String {
        return "Toplam: \(total), Onaylı: \(approved), Bekleyen: \(pending)"
    }
}
