//
//  LoginView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 23.09.2025.
//

import SwiftUI

// MARK: - LoginView
// Kullanıcı giriş ekranı
struct LoginView: View {
    
    // MARK: - Properties
    @StateObject private var viewModel = AuthenticationViewModel()
    @EnvironmentObject var networkManager: NetworkManager
    @State private var showRegister = false
    @State private var showForgotPassword = false
    @State private var showPassword = false
    
    private var loginAlertBinding: Binding<Bool> {
        Binding(
            get: { viewModel.showAlert && !showRegister && !showForgotPassword },
            set: { newValue in
                viewModel.showAlert = newValue
            }
        )
    }
    
    // MARK: - Body
    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 32) {
                    
                    // Header Section
                    headerSection
                        .padding(.top, 60)
                    
                    // Login Form
                    loginFormSection
                    
                    // Action Buttons
                    actionButtonsSection
                    
                    // Register Section
                    registerSection
                    
                    Spacer()
                }
                .frame(minHeight: geometry.size.height)
                .padding(.horizontal, 24)
            }
        }
        .background(backgroundGradient)
        .navigationBarHidden(true)
        .alert(viewModel.alertTitle, isPresented: loginAlertBinding) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(viewModel.alertMessage)
        }
        .sheet(isPresented: $showRegister) {
            RegisterView(viewModel: viewModel)
        }
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView(viewModel: viewModel)
        }
    }
     
    // MARK: - View Components
    private var backgroundGradient: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                Color.ankaraBlue.opacity(0.3),
                Color.ankaraGold.opacity(0.25)
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            // Logo
            Image(systemName: "books.vertical.fill")
                .font(.system(size: 60))
                .foregroundColor(.ankaraBlue)
            
            // Başlık
            VStack(spacing: 8) {
                Text("Kütüphane")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Yönetim Sistemi")
                    .font(.title2)
                    .fontWeight(.medium)
                    .foregroundColor(.ankaraLightBlue)
            }
            
            Text("Admin ve Süper Admin Girişi")
                .font(.subheadline)
                .foregroundColor(.ankaraLightBlue)
                .padding(.top, 8)
        }
    }
    
    private var loginFormSection: some View {
        VStack(spacing: 20) {
            // Email Field
            VStack(alignment: .leading, spacing: 8) {
                Text("E-posta")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                HStack {
                    Image(systemName: "envelope")
                        .foregroundColor(.gray)
                        .frame(width: 20)
                    
                    TextField("admin@example.com", text: viewModel.loginEmailBinding)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color(.systemBackground))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
            }
            
            // Password Field
            VStack(alignment: .leading, spacing: 8) {
                Text("Şifre")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                HStack {
                    Image(systemName: "lock")
                        .foregroundColor(.gray)
                        .frame(width: 20)
                    
                    Group {
                        if showPassword {
                            TextField("Şifrenizi girin", text: viewModel.loginPasswordBinding)
                        } else {
                            SecureField("Şifrenizi girin", text: viewModel.loginPasswordBinding)
                        }
                    }
                    
                    Button(action: { showPassword.toggle() }) {
                        Image(systemName: showPassword ? "eye.slash" : "eye")
                            .foregroundColor(.gray)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color(.systemBackground))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
            }
        }
        .padding(.horizontal, 8)
    }
    
    private var actionButtonsSection: some View {
        VStack(spacing: 16) {
            // Login Button
            Button(action: viewModel.performLogin) {
                HStack {
                    if viewModel.isLoginLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                        Text("Giriş Yap")
                    }
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(viewModel.loginButtonColor)
                .cornerRadius(12)
                .disabled(viewModel.loginButtonDisabled)
            }
            
            // Forgot Password Button
            Button(action: { showForgotPassword = true }) {
                Text("Şifremi Unuttum")
                    .font(.subheadline)
                    .foregroundColor(.ankaraBlue)
            }
            .disabled(!networkManager.isOnline)
            
            // Offline Warning
            if !networkManager.isOnline {
                HStack {
                    Image(systemName: "wifi.slash")
                    Text("Giriş için internet bağlantısı gereklidir")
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
    
    private var registerSection: some View {
        VStack(spacing: 12) {
            Divider()
                .padding(.horizontal, 40)
            
            Text("Hesabınız yok mu?")
                .font(.subheadline)
                .foregroundColor(.ankaraLightBlue)
            
            Button(action: { showRegister = true }) {
                HStack {
                    Image(systemName: "person.badge.plus")
                    Text("Yeni Hesap Oluştur")
                }
                .font(.headline)
                .foregroundColor(.ankaraBlue)
                .padding(.horizontal, 32)
                .padding(.vertical, 12)
                .background(Color.ankaraBlue.opacity(0.1))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.ankaraBlue, lineWidth: 1)
                )
            }
            .disabled(!networkManager.isOnline)
        }
    }
}

// MARK: - Preview
struct LoginView_Previews: PreviewProvider {
    static var previews: some View {
        LoginView()
            .environmentObject(NetworkManager.shared)
    }
}
