//
//  ErrorView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 18.09.2025.
//

import Foundation
import SwiftUI


// MARK: - ErrorView
// Hata durumu gösterimi
struct ErrorView: View {
    
    let message : String
    let retryAction : () -> Void
    
    var body: some View {
        ZStack{
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 24){
                // Hata ikonu
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.red)
                
                // Hata mesajı
                VStack(spacing: 12) {
                    Text("Bir Hata Oluştu")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text(message)
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 32)
                }
                
                // Tekrar dene butonu
                Button(action: retryAction) {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("Tekrar Dene")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .cornerRadius(10)
                }
            }
        }   
    }
}

#Preview {
    ErrorView(
        message: "Sunucuya bağlanılamıyor. Lütfen internet bağlantınızı kontrol edin.",
        retryAction: {
            print("🔄 Tekrar dene butonuna basıldı")
        }
    )
}
