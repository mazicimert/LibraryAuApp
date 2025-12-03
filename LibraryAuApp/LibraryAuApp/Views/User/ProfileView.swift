//
//  ProfileView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 24.09.2025.
//

import SwiftUI
import Combine

// MARK: - ProfileView
// Profil ekranı
struct ProfileView: View {
    @StateObject private var viewModel = AuthenticationViewModel()
    @EnvironmentObject var networkManager: NetworkManager
    @State private var showingLogoutConfirmation = false
    @State private var showingSettings = false
    @State private var showingTrash = false
    @State private var showingDeleteAccountAlert = false
    @State private var deleteAccountPassword = ""

    // Logo kontrolü
    private var hasLogo: Bool {
        UIImage(named: "ankara_university_logo_black") != nil
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.clear
                
                VStack(spacing: 0) {
                    
                    // Büyük başlık ve logo bölümü
                    headerSection
                        .padding(.horizontal)
                        .padding(.top, 8)
                    
                    ScrollView {
                        VStack(spacing: 24) {
                            // Kullanıcı bilgileri
                            if let adminUser = viewModel.currentUser {
                                userProfileSection(adminUser: adminUser)
                                
                                // Ağ durumu
                                networkStatusSection
                                
                                // Kullanıcı istatistikleri
                                userStatsSection(adminUser: adminUser)
                                
                                Spacer(minLength: 40)
                                
                                // Çıkış butonu
                                logoutButton
                                    .padding(.bottom, 30)
                            } else {
                                // Kullanıcı bilgisi yüklenemedi
                                userLoadErrorView
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                
                // Loading overlay
                if viewModel.isLoginLoading {
                    LoadingOverlayView(message: "Çıkış yapılıyor...")
                }
            }
            .ankaraBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    
                    // Sadece Süper Admin için Çöp Kutusu Butonu
                    if viewModel.isSuperAdmin {
                        Button(action: {
                            showingTrash = true
                        }) {
                            Image(systemName: "trash")
                                .font(.body)
                                .foregroundStyle(Color.ankaraLightBlue)
                        }
                    }
                    
                    // Mevcut Ayarlar Butonu
                    Button(action: {
                        showingSettings = true
                    }) {
                        Image(systemName: "gearshape")
                            .font(.body)
                            .foregroundStyle(Color.ankaraLightBlue)
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showingTrash) {
                TrashView()
            }
        }
        .navigationViewStyle(.stack)
        .accentColor(.ankaraLightBlue)
        .confirmationDialog(
            "Çıkış Yap",
            isPresented: $showingLogoutConfirmation,
            titleVisibility: .visible
        ) {
            Button("Çıkış Yap", role: .destructive) {
                viewModel.performLogout()
            }
            Button("İptal", role: .cancel) { }
        } message: {
            Text("Çıkış yapmak istediğinizden emin misiniz?")
        }
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(viewModel.alertMessage)
        }
    }
        
    
    // MARK: - Header Section (Büyük başlık + Logo)
    private var headerSection: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Profil")
                .font(.system(size: 34, weight: .bold))
                .foregroundColor(.primary)
            
            Spacer()
            
            // Logo
            if hasLogo {
                Image("ankara_university_logo_black")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 50, height: 50)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
            } else {
                // Fallback icon
                Image(systemName: "building.columns.fill")
                    .font(.title2)
                    .foregroundColor(.ankaraLightBlue)
                    .frame(width: 36, height: 36)
            }
            
        }
        .padding(.trailing, 12)
        .padding(.bottom, 4)
    }
    
    // MARK: - User Profile Section
    @ViewBuilder
    private func userProfileSection(adminUser: AdminUser) -> some View {
        VStack(spacing: 12) {
            // Profil ikonu
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.ankaraBlue,
                                Color.ankaraLightBlue
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 100, height: 100)
                    .shadow(color: Color.ankaraBlue.opacity(0.3), radius: 8, x: 0, y: 4)
                
                Image(systemName: "person.fill")
                    .font(.system(size: 50, weight: .medium))
                    .foregroundColor(.white)
            }
            .padding(.top, 20)
            
            Text(adminUser.displayName)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            Text(adminUser.email)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            // Rol rozeti
            Text(adminUser.roleText)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    (adminUser.isSuperAdmin ? Color.purple : Color.ankaraBlue)
                        .opacity(0.15)
                )
                .foregroundColor(adminUser.isSuperAdmin ? .purple : .ankaraBlue)
                .cornerRadius(8)
        }
    }
    
    // MARK: - Network Status Section
    private var networkStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Bağlantı Durumu")
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack(spacing: 12) {
                // Status icon
                Image(systemName: networkManager.isOnline ? "wifi" : "wifi.slash")
                    .font(.title3)
                    .foregroundColor(networkManager.isOnline ? .green : .red)
                    .frame(width: 40, height: 40)
                    .background(
                        (networkManager.isOnline ? Color.green : Color.red)
                            .opacity(0.1)
                    )
                    .cornerRadius(8)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(networkManager.isOnline ? "Çevrimiçi" : "Çevrimdışı")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Text(networkManager.syncStatusInfo)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                Spacer()
            }
            .padding()
            .background(Color(.systemBackground).opacity(0.5))
            .cornerRadius(10)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
    
    // MARK: - User Stats Section
    @ViewBuilder
    private func userStatsSection(adminUser: AdminUser) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Hesap Bilgileri")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 12) {
                // Hesap Türü
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: adminUser.isSuperAdmin ? "star.fill" : "person.badge.key")
                            .foregroundColor(adminUser.isSuperAdmin ? .purple : .blue)
                        Text("Hesap Türü")
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Text(adminUser.isSuperAdmin ? "Süper Admin" : "Admin")
                        .fontWeight(.medium)
                        .foregroundColor(adminUser.isSuperAdmin ? .purple : .blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background((adminUser.isSuperAdmin ? Color.purple : Color.blue).opacity(0.1))
                        .cornerRadius(6)
                }
                
                Divider()
                
                // Durum
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: adminUser.isActive ? "checkmark.circle.fill" : "clock.fill")
                            .foregroundColor(adminUser.isActive ? .green : .orange)
                        Text("Durum")
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Text(adminUser.isActive ? "Aktif" : "Beklemede")
                        .fontWeight(.medium)
                        .foregroundColor(adminUser.isActive ? .green : .orange)
                }
                
                Divider()
                
                // Kayıt Tarihi
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .foregroundColor(.blue)
                        Text("Kayıt Tarihi")
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Text(adminUser.createdAt.dateValue().turkishDateString)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                }
            }
            .font(.subheadline)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
    
    // MARK: - Logout Button
    private var logoutButton: some View {
        Button(action: {
            showingLogoutConfirmation = true
        }) {
            HStack(spacing: 12) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.headline)
                Text("Çıkış Yap")
                    .font(.headline)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    gradient: Gradient(colors: [Color.red, Color.red.opacity(0.8)]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(16)
            .shadow(color: Color.red.opacity(0.3), radius: 8, x: 0, y: 4)
        }
    }
    
    // MARK: - User Load Error View
    private var userLoadErrorView: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)
            
            Text("Kullanıcı Bilgisi Yüklenemedi")
                .font(.title3)
                .fontWeight(.bold)
            
            Text("Lütfen internet bağlantınızı kontrol edin ve tekrar giriş yapın")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            Button(action: {
                viewModel.performLogout()
            }) {
                Text("Tekrar Giriş Yap")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(Color.ankaraBlue)
                    .cornerRadius(10)
            }
        }
        .padding(.top, 80)
    }
}


// MARK: - SettingsView
struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = AuthenticationViewModel()
    @EnvironmentObject var networkManager: NetworkManager
    @State private var showingDeleteAccountConfirmation = false
    @State private var deleteAccountPassword = ""
    @State private var showingPasswordPrompt = false
    @State private var canDeleteAccount = true
    @State private var isCheckingDeletion = false
    @State private var cancellables = Set<AnyCancellable>()
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Genel")) {
                    NavigationLink(destination: Text("Bildirimler")) {
                        HStack {
                            Image(systemName: "bell.fill")
                                .foregroundColor(.orange)
                            Text("Bildirimler")
                        }
                    }
                    
                    NavigationLink(destination: Text("Görünüm")) {
                        HStack {
                            Image(systemName: "paintbrush.fill")
                                .foregroundColor(.purple)
                            Text("Görünüm")
                        }
                    }
                }
                
                Section(header: Text("Uygulama")) {
                    NavigationLink(destination: Text("Hakkında")) {
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.blue)
                            Text("Hakkında")
                        }
                    }
                    
                    NavigationLink(destination: Text("Gizlilik")) {
                        HStack {
                            Image(systemName: "lock.fill")
                                .foregroundColor(.green)
                            Text("Gizlilik")
                        }
                    }
                }
                
                Section(header: Text("Destek")) {
                    NavigationLink(destination: Text("Yardım")) {
                        HStack {
                            Image(systemName: "questionmark.circle.fill")
                                .foregroundColor(.indigo)
                            Text("Yardım")
                        }
                    }
                    
                    NavigationLink(destination: Text("Geri Bildirim")) {
                        HStack {
                            Image(systemName: "envelope.fill")
                                .foregroundColor(.red)
                            Text("Geri Bildirim")
                        }
                    }
                }
                
                // Hesap Yönetimi Bölümü
                Section(header: Text("Hesap Yönetimi")) {
                    Button(action: {
                        checkAndShowDeleteConfirmation()
                    }) {
                        HStack {
                            Image(systemName: "trash.fill")
                                .foregroundColor(.red)
                            Text("Hesabı Sil")
                                .foregroundColor(.red)
                        }
                    }
                    .disabled(!networkManager.isOnline || isCheckingDeletion)
                }
                
                Section {
                    HStack {
                        Text("Versiyon")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
            .alert("Şifrenizi Girin", isPresented: $showingPasswordPrompt) {
                SecureField("Şifre", text: $deleteAccountPassword)
                Button("İptal", role: .cancel) {
                    deleteAccountPassword = ""
                }
                Button("Hesabı Sil", role: .destructive) {
                    performDeleteAccount()
                }
            } message: {
                Text("Hesabınızı silmek için şifrenizi girmeniz gerekiyor")
            }
            .alert(
                viewModel.currentUser?.isSuperAdmin == true && !canDeleteAccount ? "İşlem Yapılamıyor" : "Hesabı Sil",
                isPresented: $showingDeleteAccountConfirmation
            ) {
                if viewModel.currentUser?.isSuperAdmin == true && !canDeleteAccount {
                    // Tek süper admin - sadece Tamam butonu
                    Button("Tamam", role: .cancel) { }
                } else {
                    // Silebilir - İptal ve Devam Et butonları
                    Button("İptal", role: .cancel) { }
                    Button("Devam Et", role: .destructive) {
                        showingPasswordPrompt = true
                    }
                }
            } message: {
                if viewModel.currentUser?.isSuperAdmin == true {
                    if canDeleteAccount {
                        Text("Hesabınızı silmek üzeresiniz. Bu işlem geri alınamaz. Devam etmek istiyor musunuz?")
                    } else {
                        Text("Sistemde tek süper admin olduğunuz için hesabınızı silemezsiniz. Önce başka bir süper admin eklemeniz gerekmektedir.")
                    }
                } else {
                    Text("Hesabınızı silmek üzeresiniz. Bu işlem geri alınamaz. Devam etmek istiyor musunuz?")
                }
            }
            .overlay {
                if isCheckingDeletion {
                    ProgressView("Kontrol ediliyor...")
                        .padding()
                        .background(.regularMaterial)
                        .cornerRadius(10)
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    private func checkAndShowDeleteConfirmation() {
        guard networkManager.isOnline else {
            return
        }
        
        isCheckingDeletion = true
        
        viewModel.checkCanDeleteAccount()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [self] completion in
                    isCheckingDeletion = false
                    if case .failure(let error) = completion {
                        print("❌ Silme kontrolü hatası: \(error.localizedDescription)")
                    }
                },
                receiveValue: { [self] canDelete in
                    canDeleteAccount = canDelete
                    showingDeleteAccountConfirmation = true
                }
            )
            .store(in: &cancellables)
    }
    
    private func performDeleteAccount() {
        guard !deleteAccountPassword.isEmpty else {
            return
        }
        
        viewModel.performDeleteAccount(password: deleteAccountPassword)
        deleteAccountPassword = ""
    }
}

// MARK: - Preview
#Preview {
    ProfileView()
        .environmentObject(NetworkManager.shared)
}
