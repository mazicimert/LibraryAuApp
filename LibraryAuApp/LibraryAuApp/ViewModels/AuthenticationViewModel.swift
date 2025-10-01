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
            showAlert(title: "Hata", message: message)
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
            showAlert(
                title: "Onay Bekleniyor",
                message: "Hesabınız süper admin tarafından onaylanmayı bekliyor."
            )
            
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
        
        guard isLoginFormValid else {
            showAlert(title: "Form Hatası", message: "Lütfen geçerli e-posta ve şifre giriniz")
            return
        }
        
        isLoginLoading = true
        
        authService.signIn(
            email: loginEmail.trimmingCharacters(in: .whitespacesAndNewlines),
            password: loginPassword
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.handleLoginError(error)
                }
            },
            receiveValue: { [weak self] _ in
                // Başarılı giriş - AuthState listener handle edecek
                self?.isLoginLoading = false
            }
        )
        .store(in: &cancellables)
    }
    
    /// Login form validasyonu
    var isLoginFormValid: Bool {
        return !loginEmail.isEmpty &&
               !loginPassword.isEmpty &&
               authService.isValidEmail(loginEmail) &&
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
        showAlert(
            title: "Kayıt Başarılı",
            message: "Hesabınız oluşturuldu. Süper admin onayı sonrasında giriş yapabileceksiniz."
        )
    }
    
    private func handleRegisterError(_ error: Error) {
        isRegisterLoading = false
        let errorMessage = mapAuthError(error)
        showAlert(title: "Kayıt Hatası", message: errorMessage)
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
        let errorCode = (error as NSError).code
        
        switch errorCode {
        case 17011: // FIRAuthErrorCodeUserNotFound
            return "Bu e-posta adresi ile kayıtlı kullanıcı bulunamadı"
        case 17009: // FIRAuthErrorCodeWrongPassword
            return "Yanlış şifre girdiniz"
        case 17020: // FIRAuthErrorCodeNetworkError
            return "Ağ bağlantısı hatası. Lütfen internetinizi kontrol edin"
        case 17010: // FIRAuthErrorCodeInvalidEmail
            return "Geçersiz e-posta adresi"
        case 17026: // FIRAuthErrorCodeEmailAlreadyInUse
            return "Bu e-posta adresi zaten kullanımda"
        case 17007: // FIRAuthErrorCodeWeakPassword
            return "Şifre çok zayıf. Daha güçlü bir şifre seçin"
        case 17012: // FIRAuthErrorCodeUserDisabled
            return "Bu hesap devre dışı bırakılmış"
        case 17999: // FIRAuthErrorCodeTooManyRequests
            return "Çok fazla başarısız deneme. Lütfen daha sonra tekrar deneyin"
        default:
            return error.localizedDescription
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
