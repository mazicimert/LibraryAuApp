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
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Bekleme ikonu
                Image(systemName: "clock.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.orange)
                
                // Bilgi metni
                VStack(spacing: 16) {
                    Text("Onay Bekleniyor")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Hesabınız süper admin tarafından onaylanmayı bekliyor. Onaylandığında size e-posta ile bilgi verilecektir.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 32)
                }
                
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
        }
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
