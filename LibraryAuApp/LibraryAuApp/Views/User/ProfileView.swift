//
//  ProfileView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 24.09.2025.
//

import SwiftUI

// MARK: - ProfileView
// Profil ekranı
struct ProfileView: View {
    @StateObject private var viewModel = AuthenticationViewModel()
    @EnvironmentObject var networkManager: NetworkManager
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Kullanıcı bilgileri
                VStack(spacing: 12) {
                    Image(systemName: "person.circle.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                    
                    if let adminUser = viewModel.currentUser {
                        Text(adminUser.displayName)
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text(adminUser.email)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text(adminUser.roleText)
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.2))
                            .cornerRadius(8)
                            .foregroundColor(.blue)
                    }
                }
                
                // Ağ durumu
                VStack(alignment: .leading, spacing: 8) {
                    Text("Bağlantı Durumu")
                        .font(.headline)
                    
                    HStack {
                        Text(networkManager.networkStatus.emoji)
                        Text(networkManager.syncStatusInfo)
                            .font(.caption)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }
                
                // Kullanıcı istatistikleri
                if let adminUser = viewModel.currentUser {
                    userStatsSection(adminUser: adminUser)
                }
                
                Spacer()
                
                // Çıkış butonu
                Button(action: {
                    viewModel.performLogout()
                }) {
                    HStack {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text("Çıkış Yap")
                    }
                    .font(.headline)
                    .foregroundColor(.red)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.red, lineWidth: 1)
                    )
                }
            }
            .padding()
            .navigationTitle("Profil")
        }
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(viewModel.alertMessage)
        }
    }
    
    
    // MARK: - User Stats Section
    @ViewBuilder
    private func userStatsSection(adminUser: AdminUser) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Hesap Bilgileri")
                .font(.headline)
            
            VStack(spacing: 8) {
                HStack {
                    Text("Hesap Türü:")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(adminUser.isSuperAdmin ? "Süper Admin" : "Admin")
                        .fontWeight(.medium)
                        .foregroundColor(adminUser.isSuperAdmin ? .purple : .blue)
                }
                
                HStack {
                    Text("Durum:")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(adminUser.isActive ? "Aktif" : "Beklemede")
                        .fontWeight(.medium)
                        .foregroundColor(adminUser.isActive ? .green : .orange)
                }
                
                HStack {
                    Text("Kayıt Tarihi:")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(adminUser.createdAt.dateValue().turkishDateString)
                        .fontWeight(.medium)
                }
            }
            .font(.subheadline)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(10)
    }
    
    
    
    
}


// MARK: - Date Extension
extension Date {
    var turkishDateString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: self)
    }
}

// MARK: - Preview
#Preview {
    ProfileView()
        .environmentObject(NetworkManager.shared)
}

// MARK: - Preview with Mock Data
#Preview("Mock User Data") {
    // Bu preview gerçek verilerle test için kullanılabilir
    NavigationView {
        VStack(spacing: 24) {
            // Mock user bilgileri
            VStack(spacing: 12) {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                
                Text("Ahmet Yılmaz")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("ahmet@example.com")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text("Süper Admin")
                    .font(.caption)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(8)
                    .foregroundColor(.blue)
            }
            
            // Mock ağ durumu
            VStack(alignment: .leading, spacing: 8) {
                Text("Bağlantı Durumu")
                    .font(.headline)
                
                HStack {
                    Text("🟢")
                    Text("Çevrimiçi - Son senkronizasyon: 2 dk önce")
                        .font(.caption)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
            
            // Mock hesap bilgileri
            VStack(alignment: .leading, spacing: 8) {
                Text("Bağlantı Durumu")
                    .font(.headline)
                
                VStack(spacing: 8) {
                    HStack {
                        Text("Hesap Türü:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Süper Admin")
                            .fontWeight(.medium)
                            .foregroundColor(.purple)
                    }
                    
                    HStack {
                        Text("Durum:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Aktif")
                            .fontWeight(.medium)
                            .foregroundColor(.green)
                    }
                    
                    HStack {
                        Text("Kayıt Tarihi:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("15 Eylül 2024")
                            .fontWeight(.medium)
                    }
                }
                .font(.subheadline)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.gray.opacity(0.05))
            .cornerRadius(10)
            
            Spacer()
            
            // Çıkış butonu
            Button(action: {}) {
                HStack {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                    Text("Çıkış Yap")
                }
                .font(.headline)
                .foregroundColor(.red)
                .padding(.horizontal, 32)
                .padding(.vertical, 12)
                .background(Color.red.opacity(0.1))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.red, lineWidth: 1)
                )
            }
        }
        .padding()
        .navigationTitle("Profil")
    }
}
