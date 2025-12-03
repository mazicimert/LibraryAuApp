//
//  AuthenticationService.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 11.09.2025.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine
import FirebaseCore


// MARK: - AuthenticationService
// Firebase Authentication ile kullanıcı yönetimi
class AuthenticationService: ObservableObject {
    
    // MARK: - Singleton
    static let shared = AuthenticationService()
    
    // MARK: - Published Properties
    @Published var isSignedIn = false
    @Published var currentUser: User?
    @Published var currentAdminUser: AdminUser?
    @Published var authState: AuthState = .idle
    
    // MARK: - Private Properties
    private var authStateHandle: AuthStateDidChangeListenerHandle?
    private var cancellables = Set<AnyCancellable>()
    
    
    // MARK: - Init
    private init() {
        setupAuthStateListener()
    }
    
    deinit {
        if let handle = authStateHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }
    
    // MARK: - Auth State Listener
    private func setupAuthStateListener() {
        authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                self?.currentUser = user
                self?.isSignedIn = user != nil
                
                if let user = user {
                    self?.loadAdminUserData(for: user.uid)
                } else {
                    self?.currentAdminUser = nil
                    self?.authState = .signedOut
                }
            }
        }
    }
    
    // MARK: - Load Admin User Data
    private func loadAdminUserData(for userId: String) {
        FirebaseService.shared.fetchAdminUser(userId: userId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        print("⚠️ Admin kullanıcı verisi yüklenemedi: \(error)")
                        // Hata durumunda sadece signedOut yap, error state kullanma
                        // ViewModel'deki alert mekanizması devreye girecek
                        self?.authState = .signedOut
                    }
                },
                receiveValue: { [weak self] adminUser in
                    self?.currentAdminUser = adminUser
                    
                    if let adminUser = adminUser {
                        if adminUser.isActive {
                            self?.authState = .signedIn
                        } else {
                            self?.authState = .pendingApproval
                        }
                    } else {
                        print("⚠️ Admin kullanıcı verisi bulunamadı")
                        // Kullanıcı verisi bulunamadıysa signedOut yap
                        self?.authState = .signedOut
                    }
                }
            )
            .store(in: &cancellables)
    }
}

// MARK: - Authentication Methods
extension AuthenticationService {
    
    /// Kullanıcı kayıt işlemi
    /// - Parameters:
    ///   - email: E-posta adresi
    ///   - password: Şifre
    ///   - displayName: Görüntülenecek ad
    /// - Returns: Kayıt sonucu publisher
    func signUp(email: String, password: String, displayName: String) -> AnyPublisher<Void, Error> {
        // Loading state'i ViewModel'de set edilecek
        
        return Future<Void, Error> { [weak self] promise in
            Auth.auth().createUser(withEmail: email, password: password) { authResult, error in
                if let error = error {
                    // Hata ViewModel'e gönderilecek, state'i değiştirme
                    promise(.failure(error))
                    return
                }
                
                guard let user = authResult?.user else {
                    let error = AuthError.userCreationFailed
                    promise(.failure(error))
                    return
                }
                
                let newUserId = user.uid
                
                // Kullanıcı profilini güncelle
                let changeRequest = user.createProfileChangeRequest()
                changeRequest.displayName = displayName
                changeRequest.commitChanges { error in
                    if let error = error {
                        print("⚠️ Profil güncellenemedi: \(error)")
                    }
                }
                
                // Normal kayıttan gelen kullanıcılar isApproved = false (onay bekler)
                let adminUser = AdminUser(
                    email: email,
                    displayName: displayName,
                    isSuperAdmin: false
                )
                
                guard let strongSelf = self else {
                    promise(.failure(AuthError.userCreationFailed))
                    return
                }
                
                strongSelf.saveAdminUserWithId(adminUser, userId: newUserId)
                    .sink(
                        receiveCompletion: { completion in
                            if case .failure(let error) = completion {
                                promise(.failure(error))
                            }
                        },
                        receiveValue: {
                            DispatchQueue.main.async {
                                strongSelf.authState = .pendingApproval
                            }
                            promise(.success(()))
                        }
                    )
                    .store(in: &strongSelf.cancellables)
            }
        }.eraseToAnyPublisher()
    }
    
    
    /// Süper Admin tarafından admin ekleme (Otomatik onaylı, süper admin oturumu korunur)
    /// - Parameters:
    ///   - email: Yeni admin e-posta adresi
    ///   - password: Yeni admin şifresi
    ///   - displayName: Yeni admin görüntülenecek ad
    ///   - superAdminPassword: Süper admin'in şifresi (oturum doğrulama için)
    /// - Returns: Kayıt sonucu publisher (yeni admin ID'si ile)
    func createAdminBySuperAdmin(
        email: String,
        password: String,
        displayName: String,
        superAdminPassword: String,
        newAdminIsSuperAdmin: Bool
    ) -> AnyPublisher<String, Error> {
        
        return Future<String, Error> { [weak self] promise in
            
            guard let self = self else {
                promise(.failure(AuthError.userNotFound))
                return
            }
            
            guard let currentUser = Auth.auth().currentUser,
                  let superAdminEmail = currentUser.email else {
                promise(.failure(AuthError.userNotFound))
                return
            }
            
            print("🔐 Süper admin şifresi doğrulanıyor...")
            let credential = EmailAuthProvider.credential(withEmail: superAdminEmail, password: superAdminPassword)
            
            // Süper admin şifresini doğrula
            currentUser.reauthenticate(with: credential) { authResult, error in
                if let error = error {
                    print("❌ Şifre doğrulama hatası: \(error.localizedDescription)")
                    promise(.failure(AuthError.invalidCredentials))
                    return
                }
                
                print("✅ Şifre doğrulandı, *ikincil uygulama* ile yeni admin oluşturuluyor...")
                
                // --- BAŞLANGIÇ: İkincil Firebase App Çözümü ---
                
                guard let options = FirebaseApp.app()?.options else {
                    print("❌ Varsayılan Firebase app ayarları bulunamadı.")
                    promise(.failure(AuthError.userCreationFailed))
                    return
                }
                
                let secondaryAppName = "AdminCreationApp-\(UUID().uuidString)"
                FirebaseApp.configure(name: secondaryAppName, options: options)
                
                guard let secondaryApp = FirebaseApp.app(name: secondaryAppName) else {
                    print("❌ İkincil Firebase app başlatılamadı.")
                    promise(.failure(AuthError.userCreationFailed))
                    return
                }
                
                let secondaryAuth = Auth.auth(app: secondaryApp)
                
                secondaryAuth.createUser(withEmail: email, password: password) { authResult, error in
                    
                    secondaryApp.delete { _ in
                        print("ℹ️ İkincil app silindi: \(secondaryAppName)")
                    }
                    
                    if let error = error {
                        print("❌ secondaryAuth.createUser hatası: \(error.localizedDescription)")
                        promise(.failure(error))
                        return
                    }
                    
                    guard let newUser = authResult?.user else {
                        print("❌ newUser nil")
                        promise(.failure(AuthError.userCreationFailed))
                        return
                    }
                    
                    let newUserId = newUser.uid
                    print("✅ Yeni Firebase Auth kullanıcısı oluşturuldu: \(newUserId)")
                    
                    let changeRequest = newUser.createProfileChangeRequest()
                    changeRequest.displayName = displayName
                    changeRequest.commitChanges { error in
                        if let error = error {
                            print("⚠️ Yeni kullanıcının Auth profili güncellenemedi: \(error)")
                        } else {
                            print("✅ Yeni kullanıcının Auth profili güncellendi")
                        }
                    }
                    
                    // --- Firestore'a Kaydetme (Süper Admin olarak) ---
                    
                    var adminUser = AdminUser(
                        email: email,
                        displayName: displayName,
                        isSuperAdmin: newAdminIsSuperAdmin
                    )
                    adminUser.isApproved = true
                    
                    print("💾 Firestore'a kaydediliyor (Süper Admin yetkisiyle)...")
                    
                    self.saveAdminUserWithId(adminUser, userId: newUserId)
                        .sink(
                            receiveCompletion: { completion in
                                if case .failure(let error) = completion {
                                    print("❌ Firestore kayıt hatası: \(error.localizedDescription)")
                                    promise(.failure(error))
                                } else {
                                    print("✅ Firestore'a kayıt tamamlandı.")
                                    promise(.success(newUserId))
                                }
                            },
                            receiveValue: { _ in
                                // Completion'da handle ediliyor
                            }
                        )
                        .store(in: &self.cancellables)
                }
            }
        }.eraseToAnyPublisher()
    }
    
    /// Admin kullanıcıyı belirli bir ID ile kaydet (Süper admin tarafından eklenen adminler için)
    private func saveAdminUserWithId(_ adminUser: AdminUser, userId: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            let userData: [String: Any] = [
                "email": adminUser.email,
                "displayName": adminUser.displayName,
                "createdAt": adminUser.createdAt,
                "isApproved": adminUser.isApproved,
                "isSuperAdmin": adminUser.isSuperAdmin
            ]
            
            print("📝 Kayıt verileri: \(userData)")
            
            Firestore.firestore()
                .collection("adminUsers")
                .document(userId)
                .setData(userData) { error in
                    if let error = error {
                        print("❌ Firestore setData hatası: \(error.localizedDescription)")
                        promise(.failure(error))
                    } else {
                        print("✅ Firestore'a başarıyla kaydedildi: \(userId)")
                        promise(.success(()))
                    }
                }
        }.eraseToAnyPublisher()
    }
    
    /// Kullanıcı giriş işlemi
    /// - Parameters:
    ///   - email: E-posta adresi
    ///   - password: Şifre
    /// - Returns: Giriş sonucu publisher
    func signIn(email: String, password: String) -> AnyPublisher<Void, Error> {
        // Loading state'i ViewModel'de set edilecek
        
        return Future<Void, Error> { promise in
            Auth.auth().signIn(withEmail: email, password: password) { authResult, error in
                
                if let error = error {
                    // Hata ViewModel'e gönderilecek, state'i değiştirme
                    promise(.failure(error))
                    return
                }
                
                // AuthStateListener otomatik olarak kullanıcı durumunu güncelleyecek
                promise(.success(()))
            }
        }.eraseToAnyPublisher()
    }
    
    /// Kullanıcı çıkış işlemi
    func signOut() -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { [weak self] promise in
            do {
                try Auth.auth().signOut()
                DispatchQueue.main.async {
                    self?.currentUser = nil
                    self?.currentAdminUser = nil
                    self?.isSignedIn = false
                    self?.authState = .signedOut
                }
                promise(.success(()))
            } catch {
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
    /// Şifre sıfırlama e-postası gönder
    /// - Parameter email: E-posta adresi
    /// - Returns: Şifre sıfırlama sonucu publisher
    func resetPassword(email: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            Auth.auth().sendPasswordReset(withEmail: email) { error in
                if let error = error {
                    promise(.failure(error))
                } else {
                    promise(.success(()))
                }
            }
        }.eraseToAnyPublisher()
    }
    
    /// E-posta doğrulama gönder
    func sendEmailVerification() -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            guard let user = Auth.auth().currentUser else {
                promise(.failure(AuthError.userNotFound))
                return
            }
            
            user.sendEmailVerification { error in
                if let error = error {
                    promise(.failure(error))
                } else {
                    promise(.success(()))
                }
            }
        }.eraseToAnyPublisher()
    }
    
    /// Kullanıcı hesabını sil
    /// - Parameter password: Kullanıcının mevcut şifresi (re-authentication için)
    /// - Returns: Silme işlemi sonucu publisher
    func deleteAccount(password: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { [weak self] promise in
            guard let self = self else {
                promise(.failure(AuthError.userNotFound))
                return
            }
            
            guard let user = Auth.auth().currentUser,
                  let email = user.email else {
                promise(.failure(AuthError.userNotFound))
                return
            }
            
            // Önce kullanıcıyı yeniden doğrula (güvenlik için gerekli)
            let credential = EmailAuthProvider.credential(withEmail: email, password: password)
            
            user.reauthenticate(with: credential) { authResult, error in
                if let error = error {
                    print("❌ Kullanıcı doğrulama hatası: \(error.localizedDescription)")
                    promise(.failure(AuthError.invalidCredentials))
                    return
                }
                
                // Kullanıcı ID'sini al
                let userId = user.uid
                
                // Önce Firestore'daki kullanıcı kaydını sil
                let db = Firestore.firestore()
                db.collection("adminUsers").document(userId).delete { firestoreError in
                    if let firestoreError = firestoreError {
                        print("❌ Firestore kullanıcı kaydı silinemedi: \(firestoreError.localizedDescription)")
                        // Firestore hatası olsa bile devam et
                    }
                    
                    // Auth kullanıcısını sil
                    user.delete { authError in
                        if let authError = authError {
                            print("❌ Auth kullanıcı silinemedi: \(authError.localizedDescription)")
                            promise(.failure(authError))
                        } else {
                            print("✅ Kullanıcı hesabı başarıyla silindi")
                            DispatchQueue.main.async {
                                self.currentUser = nil
                                self.currentAdminUser = nil
                                self.isSignedIn = false
                                self.authState = .signedOut
                            }
                            promise(.success(()))
                        }
                    }
                }
            }
        }.eraseToAnyPublisher()
    }
}

// MARK: - User Permission Checks
extension AuthenticationService {
    
    /// Süper admin yetkisi var mı?
    var isSuperAdmin: Bool {
        return currentAdminUser?.isSuperAdmin ?? false
    }
    
    /// Admin yetkisi var mı? (onaylanmış)
    var isApprovedAdmin: Bool {
        return currentAdminUser?.isActive ?? false
    }
    
    /// Belirli bir izin var mı kontrol et
    /// - Parameter permission: Kontrol edilecek izin
    /// - Returns: İzin varsa true
    func hasPermission(_ permission: Permission) -> Bool {
        guard let adminUser = currentAdminUser, adminUser.isActive else {
            return false
        }
        
        let userRole: UserRole = adminUser.isSuperAdmin ? .superAdmin : .admin
        return userRole.permissions.contains(permission)
    }
    
    /// Birden fazla izin var mı kontrol et
    /// - Parameter permissions: Kontrol edilecek izinler
    /// - Returns: Tüm izinler varsa true
    func hasPermissions(_ permissions: [Permission]) -> Bool {
        return permissions.allSatisfy { hasPermission($0) }
    }
}

// MARK: - Helper Methods
extension AuthenticationService {
    
    /// E-posta validasyonu
    /// - Parameter email: Kontrol edilecek e-posta
    /// - Returns: Geçerli ise true
    func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    /// Şifre validasyonu
    /// - Parameter password: Kontrol edilecek şifre
    /// - Returns: (geçerli mi, hata mesajı)
    func validatePassword(_ password: String) -> (isValid: Bool, message: String?) {
        if password.count < 6 {
            return (false, "Şifre en az 6 karakter olmalıdır")
        }
        
        if password.count > 50 {
            return (false, "Şifre 50 karakterden uzun olamaz")
        }
        
        // Basit güvenlik kontrolleri
        let hasLetter = password.rangeOfCharacter(from: .letters) != nil
        let hasNumber = password.rangeOfCharacter(from: .decimalDigits) != nil
        
        if !hasLetter || !hasNumber {
            return (false, "Şifre en az bir harf ve bir rakam içermelidir")
        }
        
        return (true, nil)
    }
    
    /// Form validasyonu (kayıt için)
    /// - Parameters:
    ///   - email: E-posta
    ///   - password: Şifre
    ///   - displayName: Görüntülenecek ad
    /// - Returns: (geçerli mi, hata mesajları)
    func validateRegistrationForm(email: String, password: String, displayName: String) -> (isValid: Bool, errors: [String]) {
        var errors: [String] = []
        
        if displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors.append("Ad soyad boş olamaz")
        }
        
        if !isValidEmail(email) {
            errors.append("Geçerli bir e-posta adresi giriniz")
        }
        
        let passwordValidation = validatePassword(password)
        if !passwordValidation.isValid, let message = passwordValidation.message {
            errors.append(message)
        }
        
        return (errors.isEmpty, errors)
    }
}

// MARK: - Auth State Enum
enum AuthState: Equatable {
    case idle
    case loading
    case signedIn
    case signedOut
    case pendingApproval
    case error(String)
    
    var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }
    
    var errorMessage: String? {
        if case .error(let message) = self { return message }
        return nil
    }
}

// MARK: - Auth Errors
enum AuthError: Error, LocalizedError {
    case userCreationFailed
    case userNotFound
    case invalidCredentials
    case networkError
    case userNotApproved
    
    var errorDescription: String? {
        switch self {
        case .userCreationFailed:
            return "Kullanıcı oluşturulamadı"
        case .userNotFound:
            return "Kullanıcı bulunamadı"
        case .invalidCredentials:
            return "Geçersiz kullanıcı bilgileri veya şifre"
        case .networkError:
            return "Ağ bağlantı hatası"
        case .userNotApproved:
            return "Kullanıcı henüz onaylanmamış"
        }
    }
}
