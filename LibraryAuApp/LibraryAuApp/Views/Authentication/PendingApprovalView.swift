//
//  PendingApprovalView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 24.09.2025.
//

import SwiftUI

// MARK: - PendingApprovalView
// Onay bekleme ekranı - AuthenticationViewModel ile
struct PendingApprovalView: View {
    @StateObject private var viewModel = AuthenticationViewModel()
    
    var body: some View {
        ZStack {
            Color.clear
            
            VStack(spacing: 32) {
                Spacer()
                
                // Bekleme ikonu
                ZStack {
                    // Arka plan çemberleri
                    Circle()
                        .fill(Color.orange.opacity(0.15))
                        .frame(width: 180, height: 180)
                    
                    Circle()
                        .stroke(Color.orange.opacity(0.3), lineWidth: 2)
                        .frame(width: 160, height: 160)
                    
                    // Ana ikon
                    Image(systemName: "clock.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.orange)
                        .shadow(color: Color.orange.opacity(0.3), radius: 10, x: 0, y: 5)
                }
                .padding(.bottom, 8)
                
                // Bilgi metni
                VStack(spacing: 16) {
                    Text("Onay Bekleniyor")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    Text("Hesabınız süper admin tarafından onaylanmayı bekliyor. Lütfen daha sonra tekrar giriş yapmayı deneyin.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 32)
                        .lineSpacing(4)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                .background(.thinMaterial)
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                .padding(.horizontal, 24)
                
                // Bilgilendirme kartı
                HStack(spacing: 12) {
                    Image(systemName: "info.circle.fill")
                        .font(.title3)
                        .foregroundColor(.blue)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ne yapmalıyım?")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        Text("Hesabınız onaylandığında tekrar giriş yapabileceksiniz")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Çıkış butonu
                Button(action: {
                    viewModel.performLogout()
                }) {
                    HStack(spacing: 12) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .font(.headline)
                        Text("Çıkış Yap")
                            .font(.headline)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [Color.red, Color.red.opacity(0.8)]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(12)
                    .shadow(color: Color.red.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
        .ankaraBackground()
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(viewModel.alertMessage)
        }
    }
}

// MARK: - Preview
#Preview {
    PendingApprovalView()
}
