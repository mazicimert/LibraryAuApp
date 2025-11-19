//
//  SharedComponents.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 18.09.2025.
//

import Foundation
import SwiftUI

// MARK: - LoadingOverlayView
// Overlay loading indicator
struct LoadingOverlayView: View {
    let message: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.2)
                
                Text(message)
                    .foregroundColor(.white)
                    .font(.subheadline)
            }
            .padding(24)
            .background(Color.black.opacity(0.3))
            .cornerRadius(12)
        }
    }
}

// MARK: - EmptyStateView
// Boş durum göstergesi
struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    let actionTitle: String?
    let action: (() -> Void)?
    
    init(icon: String, title: String, message: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.icon = icon
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }
    
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            VStack(spacing: 8) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .cornerRadius(10)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

// MARK: - StatCard
// İstatistik kartı
struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.1))
        .cornerRadius(8)
    }
}



// MARK: - CustomButton
// Özelleştirilebilir buton
struct CustomButton: View {
    let title: String
    let icon: String?
    let style: ButtonStyle
    let action: () -> Void
    
    enum ButtonStyle {
        case primary
        case secondary
        case destructive
        case outline
        
        var backgroundColor: Color {
            switch self {
            case .primary: return .blue
            case .secondary: return .gray.opacity(0.2)
            case .destructive: return .red.opacity(0.1)
            case .outline: return .clear
            }
        }
        
        var foregroundColor: Color {
            switch self {
            case .primary: return .white
            case .secondary: return .primary
            case .destructive: return .red
            case .outline: return .blue
            }
        }
        
        var borderColor: Color? {
            switch self {
            case .destructive: return .red
            case .outline: return .blue
            default: return nil
            }
        }
    }
    
    init(title: String, icon: String? = nil, style: ButtonStyle = .primary, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.style = style
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
            .font(.headline)
            .foregroundColor(style.foregroundColor)
            .padding(.horizontal, 32)
            .padding(.vertical, 12)
            .background(style.backgroundColor)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(style.borderColor ?? Color.clear, lineWidth: 1)
            )
        }
    }
}

// MARK: - Previews
#Preview("Loading Overlay") {
    ZStack {
        Color.blue.ignoresSafeArea()
        LoadingOverlayView(message: "Yükleniyor...")
    }
}

#Preview("Empty State") {
    EmptyStateView(
        icon: "books.vertical",
        title: "Kitap Bulunamadı",
        message: "Henüz hiç kitap eklenmemiş. Yeni kitap eklemek için aşağıdaki butona tıklayın.",
        actionTitle: "Kitap Ekle"
    ) {
        print("Add book tapped")
    }
}

#Preview("Empty State - No Action") {
    EmptyStateView(
        icon: "wifi.slash",
        title: "İnternet Bağlantısı Yok",
        message: "Lütfen internet bağlantınızı kontrol edin ve tekrar deneyin."
    )
}

#Preview("Stat Cards") {
    HStack {
        StatCard(title: "Toplam", value: "156", color: .blue)
        StatCard(title: "Ödünç", value: "23", color: .green)
        StatCard(title: "Geciken", value: "5", color: .red)
        StatCard(title: "Mevcut", value: "133", color: .purple)
    }
    .padding()
}

#Preview("Custom Buttons") {
    VStack(spacing: 16) {
        CustomButton(title: "Ana Buton", icon: "checkmark", style: .primary) {
            print("Primary button tapped")
        }
        
        CustomButton(title: "İkincil Buton", style: .secondary) {
            print("Secondary button tapped")
        }
        
        CustomButton(title: "Sil", icon: "trash", style: .destructive) {
            print("Destructive button tapped")
        }
        
        CustomButton(title: "Detaylar", icon: "info.circle", style: .outline) {
            print("Outline button tapped")
        }
    }
    .padding()
}
