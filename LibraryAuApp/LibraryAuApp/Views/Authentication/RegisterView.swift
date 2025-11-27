//
//  RegisterView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 23.09.2025.
//

import SwiftUI

// MARK: - RegisterView
// Kullanıcı kayıt ekranı - AuthenticationViewModel ile
struct RegisterView: View {
    
    // MARK: - Environment & ViewModel
    @ObservedObject private var viewModel = AuthenticationViewModel()
    @EnvironmentObject var networkManager: NetworkManager
    @Environment(\.dismiss) var dismiss
    
    // MARK: - State Properties
    @State private var showPassword = false
    @State private var showConfirmPassword = false
    
    init(viewModel: AuthenticationViewModel) {
        self._viewModel = ObservedObject(initialValue: viewModel)
    }
    
    // MARK: - Body
    var body: some View {
        NavigationView {
            ZStack {
                Color.clear
                
                ScrollView {
                    VStack(spacing: 24) {
                        
                        // Header
                        headerSection
                            .padding(.top, 20)
                        
                        // Registration Form
                        registrationFormSection
                        
                        // Validation Errors
                        if !viewModel.registerValidationErrors.isEmpty {
                            validationErrorsSection
                        }
                        
                        // Register Button
                        registerButtonSection
                        
                        // Info Section
                        infoSection
                        
                        Spacer()
                    }
                    .padding(.horizontal, 24)
                }
            }
            .ankaraBackground()
            .navigationTitle("Yeni Hesap")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
        }
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("Tamam") {
                if viewModel.alertTitle == "Kayıt Başarılı" {
                    dismiss()
                }
            }
        } message: {
            Text(viewModel.alertMessage)
        }
    }
    
    // MARK: - View Components
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.badge.plus.fill")
                .font(.system(size: 50))
                .foregroundColor(.ankaraBlue)
                .shadow(color: Color.ankaraBlue.opacity(0.3), radius: 8, x: 0, y: 4)
            
            Text("Admin Hesabı Oluştur")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Bilgilerinizi girin ve süper admin onayını bekleyin")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
    }
    
    private var registrationFormSection: some View {
        VStack(spacing: 20) {
            
            // Display Name Field
            FormFieldView(
                title: "Ad Soyad",
                placeholder: "Adınız Soyadınız",
                text: viewModel.registerDisplayNameBinding,
                icon: "person.fill",
                keyboardType: .default
            )
            
            // Email Field
            FormFieldView(
                title: "E-posta",
                placeholder: "admin@example.com",
                text: viewModel.registerEmailBinding,
                icon: "envelope.fill",
                keyboardType: .emailAddress
            )
            
            // Password Field
            SecureFormFieldView(
                title: "Şifre",
                placeholder: "En az 6 karakter",
                text: viewModel.registerPasswordBinding,
                showPassword: $showPassword,
                icon: "lock.fill"
            )
            
            // Confirm Password Field
            SecureFormFieldView(
                title: "Şifre Tekrar",
                placeholder: "Şifrenizi tekrar girin",
                text: viewModel.registerConfirmPasswordBinding,
                showPassword: $showConfirmPassword,
                icon: "lock.fill"
            )
        }
    }
    
    private var validationErrorsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.ankaraDanger)
                Text("Lütfen aşağıdaki hataları düzeltin:")
                    .font(.headline)
                    .foregroundColor(.ankaraDanger)
            }
            
            ForEach(viewModel.registerValidationErrors, id: \.self) { error in
                HStack(alignment: .top) {
                    Text("•")
                        .foregroundColor(.ankaraDanger)
                    Text(error)
                        .font(.subheadline)
                        .foregroundColor(.ankaraDanger)
                    Spacer()
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.ankaraDanger.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.ankaraDanger.opacity(0.3), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
    }
    
    private var registerButtonSection: some View {
        VStack(spacing: 16) {
            // Register Button
            Button(action: {
                viewModel.performRegistration()
            }) {
                HStack {
                    if viewModel.isRegisterLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "person.badge.plus")
                        Text("Hesap Oluştur")
                    }
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(registerButtonBackground)
                .cornerRadius(12)
                .shadow(
                    color: viewModel.registerButtonDisabled ? .clear : Color.ankaraBlue.opacity(0.3),
                    radius: 8,
                    x: 0,
                    y: 4
                )
                .disabled(viewModel.registerButtonDisabled)
            }
            
            // Offline Warning
            if !networkManager.isOnline {
                HStack {
                    Image(systemName: "wifi.slash")
                    Text("Kayıt için internet bağlantısı gereklidir")
                }
                .font(.caption)
                .foregroundColor(.ankaraWarning)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.ankaraWarning.opacity(0.1))
                .cornerRadius(8)
            }
        }
    }
    
    private var infoSection: some View {
        VStack(spacing: 12) {
            Divider()
                .padding(.horizontal, 40)
            
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.ankaraBlue)
                    Text("Önemli Bilgi")
                        .font(.headline)
                        .foregroundColor(.ankaraBlue)
                }
                
                Text("Hesabınız oluşturulduktan sonra süper admin tarafından onaylanması gerekir. Onay sürecini takip etmek için e-posta adresinizi kontrol edin.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }
            .padding(.vertical, 12)
            .background(Color.ankaraBlue.opacity(0.05))
            .cornerRadius(12)
        }
    }
    
    private var registerButtonBackground: some View {
        Group {
            if viewModel.registerButtonDisabled {
                Color.gray.opacity(0.6)
            } else {
                LinearGradient(
                    gradient: Gradient(colors: [Color.ankaraBlue, Color.ankaraLightBlue]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
        }
    }
}

// MARK: - FormFieldView
// Yeniden kullanılabilir form alanı bileşeni
struct FormFieldView: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let icon: String
    let keyboardType: UIKeyboardType
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.gray)
                    .frame(width: 20)
                
                TextField(placeholder, text: $text)
                    .keyboardType(keyboardType)
                    .autocapitalization(keyboardType == .emailAddress ? .none : .words)
                    .disableAutocorrection(keyboardType == .emailAddress)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.thinMaterial)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
        }
    }
}

// MARK: - SecureFormFieldView
// Şifre alanı için özel bileşen
struct SecureFormFieldView: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    @Binding var showPassword: Bool
    let icon: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.gray)
                    .frame(width: 20)
                
                Group {
                    if showPassword {
                        TextField(placeholder, text: $text)
                    } else {
                        SecureField(placeholder, text: $text)
                    }
                }
                
                Button(action: { showPassword.toggle() }) {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.thinMaterial)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)

        }
    }
}

// MARK: - ForgotPasswordView
// Şifre sıfırlama ekranı
struct ForgotPasswordView: View {
    @ObservedObject private var viewModel = AuthenticationViewModel()
    @EnvironmentObject var networkManager: NetworkManager
    @Environment(\.dismiss) var dismiss
    
    @State private var email = ""
    @State private var isLoading = false
    
    init(viewModel: AuthenticationViewModel) {
        self._viewModel = ObservedObject(initialValue: viewModel)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.clear
                
                VStack(spacing: 32) {
                    
                    // Header
                    VStack(spacing: 16) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.ankaraBlue)
                            .shadow(color: Color.ankaraBlue.opacity(0.3), radius: 8, x: 0, y: 4)
                        
                        
                        Text("Şifre Sıfırlama")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("E-posta adresinizi girin. Size şifre sıfırlama bağlantısı göndereceğiz.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                    
                    // Email Field
                    FormFieldView(
                        title: "E-posta",
                        placeholder: "admin@example.com",
                        text: $email,
                        icon: "envelope.fill",
                        keyboardType: .emailAddress
                    )
                    .padding(.horizontal, 24)
                    
                    // Send Button
                    Button(action: {
                        viewModel.sendPasswordReset(email: email)
                    }) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "paperplane.fill")
                                Text("Sıfırlama Bağlantısı Gönder")
                            }
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(resetPasswordButtonBackground)
                        .cornerRadius(12)
                        .shadow(
                            color: (email.isEmpty || !networkManager.isOnline) ? .clear : Color.ankaraBlue.opacity(0.3),
                            radius: 8,
                            x: 0,
                            y: 4
                        )
                        .disabled(email.isEmpty || isLoading || !networkManager.isOnline)
                    }
                    .padding(.horizontal, 24)
                    
                    // Offline Warning
                    if !networkManager.isOnline {
                        HStack {
                            Image(systemName: "wifi.slash")
                            Text("Şifre sıfırlama için internet bağlantısı gereklidir")
                        }
                        .font(.caption)
                        .foregroundColor(.ankaraWarning)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.ankaraWarning.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    Spacer()
                }
                .padding(.top, 32)
            }
            .ankaraBackground()
            .navigationTitle("Şifre Sıfırlama")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
        }
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("Tamam") {
                if viewModel.alertTitle == "E-posta Gönderildi" {
                    dismiss()
                }
            }
        } message: {
            Text(viewModel.alertMessage)
        }
    }
    
    private var resetPasswordButtonBackground: some View {
        Group {
            if email.isEmpty || !networkManager.isOnline {
                Color.gray.opacity(0.6)
            } else {
                LinearGradient(
                    gradient: Gradient(colors: [Color.ankaraBlue, Color.ankaraLightBlue]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
        }
    }
}

// MARK: - Preview
#Preview {
    RegisterView(viewModel: AuthenticationViewModel())
        .environmentObject(NetworkManager.shared)
}

#Preview("Forgot Password") {
    ForgotPasswordView(viewModel: AuthenticationViewModel())
        .environmentObject(NetworkManager.shared)
}
