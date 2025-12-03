//
//  AuthenticationViewModel.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 20.09.2025.
//


import Foundation
import Combine
import SwiftUI

// MARK: - AuthenticationViewModel
// Authentication işlemlerini yöneten ViewModel
@MainActor
class AuthenticationViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var isSignedIn = false
    @Published var currentUser: AdminUser?
    @Published var authState: AuthState = .idle
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    
    // Login form properties
    @Published var loginEmail = ""
    @Published var loginPassword = ""
    @Published var isLoginLoading = false
    
    // Register form properties
    @Published var registerDisplayName = ""
    @Published var registerEmail = ""
    @Published var registerPassword = ""
    @Published var registerConfirmPassword = ""
    @Published var isRegisterLoading = false
    @Published var registerValidationErrors: [String] = []
    
    // MARK: - Private Properties
    private let authService = AuthenticationService.shared
    private let networkManager = NetworkManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Init
    init() {
        setupBindings()
    }
    
    // MARK: - Setup Bindings
    private func setupBindings() {
        // AuthService'den değişiklikleri dinle
        authService.$isSignedIn
            .receive(on: DispatchQueue.main)
            .assign(to: \.isSignedIn, on: self)
            .store(in: &cancellables)
        
        authService.$currentAdminUser
            .receive(on: DispatchQueue.main)
            .assign(to: \.currentUser, on: self)
            .store(in: &cancellables)
        
        authService.$authState
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.authState = state
                self?.handleAuthStateChange(state)
            }
            .store(in: &cancellables)
        
        // Register form validasyonu için real-time binding
        Publishers.CombineLatest4(
            $registerDisplayName,
            $registerEmail,
            $registerPassword,
            $registerConfirmPassword
        )
        .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
        .sink { [weak self] _, _, _, _ in
            self?.validateRegisterForm()
        }
        .store(in: &cancellables)
    }
    
    // MARK: - Auth State Handling
    private func handleAuthStateChange(_ state: AuthState) {
        switch state {
        case .error(let message):
            // SADECE beklenmeyen sistem hataları için kullan
            // Giriş/kayıt hataları zaten handleLoginError/handleRegisterError'da işleniyor
            print("⚠️ Auth State Error: \(message)")
            // Bu durumda loading'i durdur ama alert gösterme (çünkü zaten handle edildi)
            isLoginLoading = false
            isRegisterLoading = false
            
        case .loading:
            // Loading state UI'da handle ediliyor
            break
            
        case .signedIn:
            isLoginLoading = false
            clearLoginForm()
            
        case .pendingApproval:
            isRegisterLoading = false
            isLoginLoading = false
            // Onay bekleniyor mesajı kayıt başarısında gösterilecek
            
        case .signedOut:
            isLoginLoading = false
            isRegisterLoading = false
            clearAllForms()
            
        case .idle:
            break
        }
    }
}

// MARK: - Login Methods
extension AuthenticationViewModel {
    
    /// Kullanıcı giriş işlemi
    func performLogin() {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "İnternet bağlantısı gereklidir")
            return
        }
        
        let trimmedEmail = loginEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let password = loginPassword
        
        guard !trimmedEmail.isEmpty, !password.isEmpty else {
            showAlert(title: "Form Hatası", message: "E-posta ve şifre boş olamaz")
            return
        }
        
        // 4. Kırpılmış e-postanın geçerliliğini kontrol et
        guard authService.isValidEmail(trimmedEmail) else {
            showAlert(title: "Form Hatası", message: "Lütfen geçerli bir e-posta adresi giriniz")
            return
        }
        
        // DEBUG: Ne gönderiyoruz kontrolüü
        print("📧 Giriş Denemesi:")
        print("  - Email: '\(trimmedEmail)' (uzunluk: \(trimmedEmail.count))")
        print("  - Şifre uzunluğu: \(password.count)") // Kırpılmamış uzunluk
        print("  - Email geçerli mi: \(authService.isValidEmail(trimmedEmail))")
        
        isLoginLoading = true
        
        authService.signIn(email: trimmedEmail,password: password)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.handleLoginError(error)
                    }
                    // Başarı durumu authStateListener tarafından handle edilecek
                },
                receiveValue: { _ in
                    // Giriş başarılı - AuthState listener handle edecek
                    print("✅ Giriş başarılı, auth state listener devreye girecek")
                }
            )
            .store(in: &cancellables)
    }
    
    /// Login form validasyonu
    var isLoginFormValid: Bool {
        
        let trimmedEmail = loginEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return !trimmedEmail.isEmpty &&
               !loginPassword.isEmpty &&
               authService.isValidEmail(trimmedEmail) &&
               loginPassword.count >= 6
    }
    
    /// Login formunu temizle
    func clearLoginForm() {
        loginEmail = ""
        loginPassword = ""
    }
    
    private func handleLoginError(_ error: Error) {
        isLoginLoading = false
        let errorMessage = mapAuthError(error)
        showAlert(title: "Giriş Hatası", message: errorMessage)
        
        print("❌ Giriş hatası: \(errorMessage)")
    }
}

// MARK: - Register Methods
extension AuthenticationViewModel {
    
    /// Kullanıcı kayıt işlemi
    func performRegistration() {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "İnternet bağlantısı gereklidir")
            return
        }
        
        guard isRegisterFormValid else {
            showAlert(title: "Form Hatası", message: "Lütfen tüm hataları düzeltin")
            return
        }
        
        isRegisterLoading = true
        
        authService.signUp(
            email: registerEmail.trimmingCharacters(in: .whitespacesAndNewlines),
            password: registerPassword,
            displayName: registerDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.handleRegisterError(error)
                }
                // Başarı durumu authStateListener tarafından handle edilecek
            },
            receiveValue: { [weak self] _ in
                self?.handleRegisterSuccess()
            }
        )
        .store(in: &cancellables)
    }
    
    /// Register form validasyonu
    var isRegisterFormValid: Bool {
        return registerValidationErrors.isEmpty &&
               !registerDisplayName.isEmpty &&
               !registerEmail.isEmpty &&
               !registerPassword.isEmpty &&
               !registerConfirmPassword.isEmpty
    }
    
    /// Register form validasyonu (real-time)
    private func validateRegisterForm() {
        registerValidationErrors.removeAll()
        
        // Display name validation
        let trimmedName = registerDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty && trimmedName.count < 2 {
            registerValidationErrors.append("Ad soyad en az 2 karakter olmalıdır")
        }
        
        // Email validation
        if !registerEmail.isEmpty && !authService.isValidEmail(registerEmail) {
            registerValidationErrors.append("Geçerli bir e-posta adresi giriniz")
        }
        
        // Password validation
        if !registerPassword.isEmpty {
            let passwordValidation = authService.validatePassword(registerPassword)
            if !passwordValidation.isValid, let message = passwordValidation.message {
                registerValidationErrors.append(message)
            }
        }
        
        // Confirm password validation
        if !registerPassword.isEmpty && !registerConfirmPassword.isEmpty {
            if registerPassword != registerConfirmPassword {
                registerValidationErrors.append("Şifreler eşleşmiyor")
            }
        }
    }
    
    /// Register formunu temizle
    func clearRegisterForm() {
        registerDisplayName = ""
        registerEmail = ""
        registerPassword = ""
        registerConfirmPassword = ""
        registerValidationErrors.removeAll()
    }
    
    private func handleRegisterSuccess() {
        isRegisterLoading = false
        clearRegisterForm()
        
        DispatchQueue.main.async {
            self.showAlert(
                title: "Kayıt Başarılı",
                message: "Hesabınız oluşturuldu. Süper admin onayı sonrasında giriş yapabileceksiniz."
            )
        }
    }
    
    private func handleRegisterError(_ error: Error) {
        isRegisterLoading = false
        let errorMessage = mapAuthError(error)
        print("❌ Kayıt hatası: \(errorMessage)")
        
        DispatchQueue.main.async {
            self.showAlert(title: "Kayıt Hatası", message: errorMessage)
        }
    }
}

// MARK: - Password Reset Methods
extension AuthenticationViewModel {
    
    /// Şifre sıfırlama e-postası gönder
    func sendPasswordReset(email: String) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "İnternet bağlantısı gereklidir")
            return
        }
        
        guard authService.isValidEmail(email) else {
            showAlert(title: "Geçersiz E-posta", message: "Lütfen geçerli bir e-posta adresi giriniz")
            return
        }
        
        authService.resetPassword(email: email)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        let errorMessage = self?.mapAuthError(error) ?? error.localizedDescription
                        self?.showAlert(title: "Hata", message: errorMessage)
                    }
                },
                receiveValue: { [weak self] _ in
                    self?.showAlert(
                        title: "E-posta Gönderildi",
                        message: "Şifre sıfırlama bağlantısı e-posta adresinize gönderildi."
                    )
                }
            )
            .store(in: &cancellables)
    }
}

// MARK: - Logout Methods
extension AuthenticationViewModel {
    
    /// Kullanıcı çıkış işlemi
    func performLogout() {
        authService.signOut()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.showAlert(title: "Çıkış Hatası", message: error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] _ in
                    self?.clearAllForms()
                }
            )
            .store(in: &cancellables)
    }
}


// MARK: - Account Deletion Methods
extension AuthenticationViewModel {
    
    /// Hesap silme işlemi için süper admin sayısını kontrol et
    func checkCanDeleteAccount() -> AnyPublisher<Bool, Error> {
        // Eğer normal admin ise direkt silebilir
        guard currentUser?.isSuperAdmin == true else {
            return Just(true)
                .setFailureType(to: Error.self)
                .eraseToAnyPublisher()
        }
        
        // Süper admin ise, sistemde başka süper admin var mı kontrol et
        return FirebaseService.shared.fetchSuperAdminCount()
            .map { count in
                // En az 2 süper admin varsa silebilir
                return count > 1
            }
            .eraseToAnyPublisher()
    }
    
    /// Kullanıcı hesabını sil
    /// - Parameter password: Kullanıcının mevcut şifresi
    func performDeleteAccount(password: String) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Hesap silme işlemi internet bağlantısı gerektirir")
            return
        }
        
        isLoginLoading = true
        
        // Önce silme yetkisi kontrolü yap
        checkCanDeleteAccount()
            .flatMap { [weak self] canDelete -> AnyPublisher<Void, Error> in
                guard let self = self else {
                    return Fail(error: AuthError.userNotFound).eraseToAnyPublisher()
                }
                
                if !canDelete {
                    // Tek süper admin var, silemez
                    let error = NSError(
                        domain: "AccountDeletion",
                        code: -1,
                        userInfo: [NSLocalizedDescriptionKey: "Sistemde tek süper admin kaldığı için hesabınızı silemezsiniz"]
                    )
                    return Fail(error: error).eraseToAnyPublisher()
                }
                
                // Silme yetkisi var, devam et
                return self.authService.deleteAccount(password: password)
            }
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoginLoading = false
                    if case .failure(let error) = completion {
                        self?.handleDeleteAccountError(error)
                    }
                },
                receiveValue: { [weak self] _ in
                    print("✅ Hesap başarıyla silindi")
                    self?.clearAllForms()
                }
            )
            .store(in: &cancellables)
    }
    
    private func handleDeleteAccountError(_ error: Error) {
        let nsError = error as NSError
        
        // Özel hata mesajları
        if nsError.domain == "AccountDeletion" {
            showAlert(title: "Hesap Silinemedi", message: nsError.localizedDescription)
            return
        }
        
        // Firebase Auth hataları
        let errorMessage = mapAuthError(error)
        showAlert(title: "Hesap Silinemedi", message: errorMessage)
    }
}


// MARK: - Helper Methods
extension AuthenticationViewModel {
    
    /// Tüm formları temizle
    private func clearAllForms() {
        clearLoginForm()
        clearRegisterForm()
    }
    
    /// Alert göster
    private func showAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
    
    /// Firebase Auth hatalarını kullanıcı dostu mesajlara çevir
    private func mapAuthError(_ error: Error) -> String {
        let nsError = error as NSError
        let errorCode = nsError.code
        
        // Debug için hata detaylarını yazdır
        print("🔍 Auth Hatası - Kod: \(errorCode), Domain: \(nsError.domain)")
        print("🔍 Hata Mesajı: \(nsError.localizedDescription)")
        print("🔍 UserInfo: \(nsError.userInfo)")

        
        // Firebase Auth hata kodları (güncel)
        switch errorCode {
            
            // --- GÜVENLİK BİRLEŞTİRMESİ ---
            // Firebase, güvenlik nedeniyle (User Enumeration Attack) artık
            // "kullanıcı bulunamadı" veya "şifre yanlış" demez.
            // Hepsi "INVALID_CREDENTIAL" olarak döner.
        case 17004, 17008, 17009: // ERROR_INVALID_CREDENTIAL, ERROR_USER_NOT_FOUND, ERROR_WRONG_PASSWORD
            return "E-posta veya şifre hatalı. Lütfen bilgilerinizi kontrol edin"
            
        case 17005: // ERROR_INVALID_EMAIL (yanlış format)
            return "Geçersiz e-posta adresi formatı"
            
        case 17011: // ERROR_USER_DISABLED
            return "Bu hesap devre dışı bırakılmış"
            
        case 17026: // ERROR_WEAK_PASSWORD
            return "Şifre çok zayıf. En az 6 karakter, harf ve rakam içermelidir"
            
        case 17007: // ERROR_EMAIL_ALREADY_IN_USE
            return "Bu e-posta adresi zaten kullanımda"
            
        case 17020: // ERROR_NETWORK_REQUEST_FAILED
            return "Ağ bağlantısı hatası. Lütfen internetinizi kontrol edin"
            
        case 17999, 17010: // ERROR_TOO_MANY_REQUESTS
            return "Çok fazla başarısız deneme. Lütfen daha sonra tekrar deneyin"
            
        case 17012: // ERROR_REQUIRES_RECENT_LOGIN
            return "Bu işlem için yeniden giriş yapmanız gerekiyor"
            
        case 17006: // ERROR_ACCOUNT_EXISTS_WITH_DIFFERENT_CREDENTIAL
            return "Bu hesap farklı bir giriş yöntemi kullanıyor"
            
        default:
            // Bilinmeyen hatalar için domain kontrolü
            if nsError.domain == "FIRAuthErrorDomain" {
                // Firebase Auth hatası ama bilinmeyen kod
                let errorMessage = nsError.localizedDescription
                print("⚠️ Bilinmeyen Firebase Auth hatası (kod: \(errorCode))")
                
                // Hata mesajından ipucu al
                let lowercased = errorMessage.lowercased()
                if lowercased.contains("network") {
                    return "Ağ bağlantı hatası"
                }
                
                return "Giriş başarısız. Lütfen bilgilerinizi kontrol edin"
            }
            
            // Firebase dışı hata
            print("⚠️ Firebase dışı hata: \(nsError.domain), kod: \(errorCode)")
            return "Bir hata oluştu. Lütfen tekrar deneyin"
        }
    }
}

// MARK: - Computed Properties
extension AuthenticationViewModel {
    
    /// Kullanıcı süper admin mi?
    var isSuperAdmin: Bool {
        return currentUser?.isSuperAdmin ?? false
    }
    
    /// Kullanıcı onaylanmış admin mi?
    var isApprovedAdmin: Bool {
        return currentUser?.isActive ?? false
    }
    
    /// Ağ durumu mesajı
    var networkStatusMessage: String {
        return networkManager.syncStatusInfo
    }
    
    /// Login buton durumu
    var loginButtonDisabled: Bool {
        return !isLoginFormValid || isLoginLoading || !networkManager.isOnline
    }
    
    /// Register buton durumu
    var registerButtonDisabled: Bool {
        return !isRegisterFormValid || isRegisterLoading || !networkManager.isOnline
    }
    
    /// Login buton rengi
    var loginButtonColor: Color {
        if !networkManager.isOnline {
            return Color.gray.opacity(0.6)
        } else if isLoginFormValid && !isLoginLoading {
            return Color.ankaraBlue
        } else {
            return Color.gray.opacity(0.6)
        }
    }
    
    /// Register buton rengi
    var registerButtonColor: Color {
        if !networkManager.isOnline {
            return Color.gray.opacity(0.6)
        } else if isRegisterFormValid && !isRegisterLoading {
            return Color.ankaraBlue
        } else {
            return Color.gray.opacity(0.6)
        }
    }
}

// MARK: - Demo/Development Methods
#if DEBUG
extension AuthenticationViewModel {
    
    /// Demo verisi ile form doldur (sadece development için)
    func fillDemoLoginData() {
        loginEmail = "admin@test.com"
        loginPassword = "123456"
    }
    
    /// Demo kayıt verisi ile form doldur
    func fillDemoRegisterData() {
        registerDisplayName = "Test Admin"
        registerEmail = "newadmin@test.com"
        registerPassword = "123456"
        registerConfirmPassword = "123456"
    }
    
    /// Auth durumunu simüle et
    func simulateAuthState(_ state: AuthState) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.authState = state
        }
    }
}
#endif

// MARK: - Extensions for View Binding
extension AuthenticationViewModel {
    
    /// SwiftUI TextField'lar için Binding helper'ları
    var loginEmailBinding: Binding<String> {
        Binding(
            get: { self.loginEmail },
            set: { self.loginEmail = $0 }
        )
    }
    
    var loginPasswordBinding: Binding<String> {
        Binding(
            get: { self.loginPassword },
            set: { self.loginPassword = $0 }
        )
    }
    
    var registerDisplayNameBinding: Binding<String> {
        Binding(
            get: { self.registerDisplayName },
            set: { self.registerDisplayName = $0 }
        )
    }
    
    var registerEmailBinding: Binding<String> {
        Binding(
            get: { self.registerEmail },
            set: { self.registerEmail = $0 }
        )
    }
    
    var registerPasswordBinding: Binding<String> {
        Binding(
            get: { self.registerPassword },
            set: { self.registerPassword = $0 }
        )
    }
    
    var registerConfirmPasswordBinding: Binding<String> {
        Binding(
            get: { self.registerConfirmPassword },
            set: { self.registerConfirmPassword = $0 }
        )
    }
}

// MARK: - AuthenticationViewModelProtocol
// Protocol for testing and mocking
protocol AuthenticationViewModelProtocol: ObservableObject {
    var isSignedIn: Bool { get }
    var currentUser: AdminUser? { get }
    var authState: AuthState { get }
    
    func performLogin()
    func performRegistration()
    func performLogout()
    func sendPasswordReset(email: String)
}
