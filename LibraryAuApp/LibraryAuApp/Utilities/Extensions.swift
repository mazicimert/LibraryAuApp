//
//  Extensions.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 25.09.2025.
//


// MARK: - Extensions.swift
// Uygulama genelinde kullanılan uzantılar

import Foundation
import SwiftUI

// MARK: - String Extensions
extension String {
    
    /// String'i temizle (boşlukları kaldır)
    var trimmed: String {
        return trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    /// Email formatı geçerli mi?
    var isValidEmail: Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: self)
    }
    
    /// Sadece rakamları içeriyor mu?
    var isNumeric: Bool {
        return !isEmpty && allSatisfy { $0.isNumber }
    }
    
    /// Türkçe karakterleri normalize et
    var turkishNormalized: String {
        return self
            .replacingOccurrences(of: "ı", with: "i")
            .replacingOccurrences(of: "İ", with: "I")
            .replacingOccurrences(of: "ş", with: "s")
            .replacingOccurrences(of: "Ş", with: "S")
            .replacingOccurrences(of: "ğ", with: "g")
            .replacingOccurrences(of: "Ğ", with: "G")
            .replacingOccurrences(of: "ü", with: "u")
            .replacingOccurrences(of: "Ü", with: "U")
            .replacingOccurrences(of: "ö", with: "o")
            .replacingOccurrences(of: "Ö", with: "O")
            .replacingOccurrences(of: "ç", with: "c")
            .replacingOccurrences(of: "Ç", with: "C")
    }
    
    /// Arama için normalize et (küçük harf + türkçe karakter temizliği)
    var searchNormalized: String {
        return lowercased().turkishNormalized
    }
    
    /// Belirtilen uzunlukta sıfırlarla doldur
    func padded(toLength length: Int, withPad character: Character = "0") -> String {
        let padding = String(repeating: character, count: max(0, length - count))
        return padding + self
    }
    
    
}

// MARK: - Date Extensions
extension Date {
    
    /// Türkçe tarih formatı
    var turkishDateString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: self)
    }
    
    /// Kısa tarih formatı (gün/ay/yıl)
    var shortDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter.string(from: self)
    }
    
    /// Saat formatı
    var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: self)
    }
    
    /// İki tarih arasındaki gün sayısı
    func daysBetween(_ date: Date) -> Int {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: self, to: date)
        return components.day ?? 0
    }
    
    /// Tarih geçmiş mi?
    var isPast: Bool {
        return self < Date()
    }
    
    /// Tarihe gün ekle
    func addingDays(_ days: Int) -> Date {
        return Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }
}

// MARK: - Color Extensions
extension Color {
    // Ankara Üniversitesi Ana Renkleri
    static let ankaraBlue = Color(red: 0.0, green: 0.22, blue: 0.51) // #003882
    static let ankaraLightBlue = Color(red: 0.20, green: 0.47, blue: 0.80) // #3378CC
    static let ankaraGold = Color(red: 0.80, green: 0.62, blue: 0.11) // #CC9E1C
    
    // Yardımcı Renkler
    static let ankaraSuccess = Color(red: 0.0, green: 0.65, blue: 0.31) // #00A64F
    static let ankaraWarning = Color(red: 0.95, green: 0.61, blue: 0.07) // #F29C12
    static let ankaraDanger = Color(red: 0.85, green: 0.20, blue: 0.20) // #D93333
    
    // Arka Plan Renkleri
    static let ankaraBackground = Color(red: 0.98, green: 0.98, blue: 0.99) // #FAFBFC
    static let ankaraCardBackground = Color.white
    static let ankaraSectionBackground = Color(red: 0.95, green: 0.96, blue: 0.97) // #F2F4F7
    
    
    // MARK: - Durum Renkleri
    static func statusColor(for status: String) -> Color {
        switch status.lowercased() {
        case "müsait", "available", "active":
            return ankaraSuccess
        case "ödünçte", "borrowed":
            return ankaraDanger
        case "gecikmiş", "overdue":
            return ankaraDanger
        case "beklemede", "pending":
            return ankaraWarning
        default:
            return Color.gray
        }
    }
}

// MARK: - UIColor Extensions (UIKit için)
extension UIColor {
    static let ankaraBlue = UIColor(red: 0.0, green: 0.22, blue: 0.51, alpha: 1.0)
    static let ankaraLightBlue = UIColor(red: 0.20, green: 0.47, blue: 0.80, alpha: 1.0)
    static let ankaraGold = UIColor(red: 0.80, green: 0.62, blue: 0.11, alpha: 1.0)
}

// MARK: - Ankara Background Modifier
struct AnkaraBackgroundModifier: ViewModifier {
    @Environment(\.colorScheme) var colorScheme
    
    func body(content: Content) -> some View {
        ZStack {
            backgroundGradient
                .ignoresSafeArea()
            
            content
        }
    }
    
    private var backgroundGradient: some View {
        Group {
            if colorScheme == .dark {
                
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.6),
                        Color.ankaraBlue.opacity(0.7)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.2),
                        Color.ankaraLightBlue.opacity(0.7)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
    }
}


// MARK: - View Extensions
extension View {
    
    /// Ankara Üniversitesi arka plan rengi
    func ankaraBackground() -> some View {
        modifier(AnkaraBackgroundModifier())
    }
    
    
    /// Klavyeyi kapat
    func hideKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
    
    /// Loading overlay ekle
    func loadingOverlay(_ isLoading: Bool) -> some View {
        self.overlay(
            Group {
                if isLoading {
                    ZStack {
                        Color.black.opacity(0.3)
                            .ignoresSafeArea()
                        
                        VStack(spacing: 16) {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(1.2)
                            
                            Text("Yükleniyor...")
                                .foregroundColor(.white)
                                .font(.subheadline)
                        }
                        .padding(24)
                        .background(Color.black.opacity(0.7))
                        .cornerRadius(12)
                    }
                }
            }
        )
    }
}

// MARK: - Array Extensions
extension Array where Element: Identifiable {
    
    /// Element'i ID ile bul
    func first(withId id: Element.ID) -> Element? {
        return first { $0.id == id }
    }
    
    /// Element'i ID ile kaldır
    mutating func removeFirst(withId id: Element.ID) {
        if let index = firstIndex(where: { $0.id == id }) {
            remove(at: index)
        }
    }
}

// MARK: - UserDefaults Extensions
extension UserDefaults {
    
    /// Codable nesnesini kaydet
    func setCodable<T: Codable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            set(data, forKey: key)
        }
    }
    
    /// Codable nesnesini oku
    func getCodable<T: Codable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

// MARK: - Publisher Extensions
import Combine

extension Publisher {
    
    /// Ana thread'de alır
    func receiveOnMain() -> Publishers.ReceiveOn<Self, DispatchQueue> {
        return receive(on: DispatchQueue.main)
    }
    
    /// Hataları handle et
    func handleError(_ handler: @escaping (Failure) -> Void) -> Publishers.HandleEvents<Self> {
        return handleEvents(receiveCompletion: { completion in
            if case .failure(let error) = completion {
                handler(error)
            }
        })
    }
}

// MARK: - Previews for Extensions
struct Extensions_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            
            // MARK: - String Extension Preview
            VStack(alignment: .leading, spacing: 8) {
                Text("Trimmed: '\("   Merhaba   ".trimmed)'")
                Text("Email geçerli mi? test@mail.com → \("test@mail.com".isValidEmail.description)")
                Text("Numeric? '12345' → \("12345".isNumeric.description)")
                Text("Türkçe normalize: 'İstanbul' → \("İstanbul".turkishNormalized)")
                Text("Arama normalize: 'ÇÖĞÜŞİ' → \("ÇÖĞÜŞİ".searchNormalized)")
                Text("Padding: '42' → \("42".padded(toLength: 5))")
            }
            .padding()
            .border(Color.gray)
            
            // MARK: - Date Extension Preview
            VStack(alignment: .leading, spacing: 8) {
                let now = Date()
                Text("Türkçe tarih: \(now.turkishDateString)")
                Text("Kısa tarih: \(now.shortDateString)")
                Text("Saat: \(now.timeString)")
                Text("5 gün sonrası: \(now.addingDays(5).shortDateString)")
                Text("Dün mü geçmiş? \(now.addingDays(-1).isPast.description)")
            }
            .padding()
            .border(Color.blue)
            
            // MARK: - View Extension Preview
            VStack(spacing: 16) {
                Text("Normal Görünüm")
                Text("Loading Overlay Örneği")
                    .loadingOverlay(true) // sürekli loading göstersin
                    .frame(height: 100)
            }
            .padding()
            
        }
        .ankaraBackground()
        .previewLayout(.sizeThatFits)
    }
}

