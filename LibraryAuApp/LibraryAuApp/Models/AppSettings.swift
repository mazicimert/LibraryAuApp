//
//  AppSettings.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 10.09.2025.
//

import Foundation
import FirebaseFirestore


// MARK: - AppSettings Model
// Uygulama genel ayarlarını ve iş kurallarını yönetir
struct AppSettings: Codable, Identifiable {
    @DocumentID var id: String?
    var maxBooksPerStudent: Int      // Öğrenci başına maksimum kitap limiti
    var defaultBorrowDays: Int       // Varsayılan ödünç süresi (gün)
    var warningDaysBeforeDue: Int    // Uyarı için kalan gün eşiği
    var allowSameBookTemplate: Bool  // Aynı kitap şablonundan birden fazla kopya alabilir mi?
    var isFirstLaunch: Bool          // İlk kurulum yapıldı mı?
    let createdAt: Timestamp
    var updatedAt: Timestamp
    
    init() {
        // Varsayılan ayarlar (prompttan alınan değerler)
        self.maxBooksPerStudent = 3
        self.defaultBorrowDays = 14
        self.warningDaysBeforeDue = 2
        self.allowSameBookTemplate = false // Aynı kitaptan alamaz
        self.isFirstLaunch = true
        self.createdAt = Timestamp()
        self.updatedAt = Timestamp()
    }
}

// MARK: - AppSettings Extension - Yardımcı İşlevler
extension AppSettings {
    
    // Ayarları güncelle
    mutating func updateSettings(maxBooks: Int? = nil,
                                 borrowDays: Int? = nil,
                                 warningDays: Int? = nil,
                                 allowSameBook: Bool? = nil) {
        if let maxBooks = maxBooks {
            self.maxBooksPerStudent = max(1, maxBooks) // Minimum 1 kitap
        }
        if let borrowDays = borrowDays {
            self.defaultBorrowDays = max(1, borrowDays) // Minimum 1 gün
        }
        if let warningDays = warningDays {
            self.warningDaysBeforeDue = max(0, warningDays)
        }
        if let allowSameBook = allowSameBook {
            self.allowSameBookTemplate = allowSameBook
        }
        self.updatedAt = Timestamp()
    }
    
    // İlk kurulum tamamlandı olarak işaretle
    mutating func markFirstLaunchComplete() {
        self.isFirstLaunch = false
        self.updatedAt = Timestamp()
    }
    
    // Ayarların geçerli olup olmadığını kontrol et
    var isValid: Bool {
        return maxBooksPerStudent > 0 &&
        defaultBorrowDays > 0 &&
        warningDaysBeforeDue >= 0
    }
    
    // Ayar özetleri string olarak
    var settingsSummary: String {
        return """
        Maksimum Kitap: \(maxBooksPerStudent)
        Ödünç Süresi: \(defaultBorrowDays) gün
        Uyarı Eşiği: \(warningDaysBeforeDue) gün
        Aynı Kitap: \(allowSameBookTemplate ? "İzin Verilir" : "İzin Verilmez")
        """
    }
}

// MARK: - NetworkStatus - Ağ Durumu
enum NetworkStatus {
    case connected
    case disconnected
    case connecting
    
    var description: String {
        switch self {
        case .connected:
            return "Çevrimiçi"
        case .disconnected:
            return "Çevrimdışı"
        case .connecting:
            return "Bağlanıyor"
        }
    }
    
    var emoji: String {
        switch self {
        case .connected:
            return "🟢"
        case .disconnected:
            return "🔴"
        case .connecting:
            return "🟡"
        }
    }
}

// MARK: - LoadingState - Yükleme Durumu
enum LoadingState : Equatable {
    case idle
    case loading
    case success
    case error(String)
    
    var isLoading: Bool {
        if case .loading = self {
            return true
        }
        return false
    }
    
    var errorMessage: String? {
        if case .error(let message) = self {
            return message
        }
        return nil
    }
}

// MARK: - UserRole - Kullanıcı Rolleri
enum UserRole: String, CaseIterable {
    case admin = "admin"
    case superAdmin = "superAdmin"
    
    var displayName: String {
        switch self {
        case .admin:
            return "Admin"
        case .superAdmin:
            return "Süper Admin"
        }
    }
    
    var permissions: [Permission] {
        switch self {
        case .admin:
            return [.manageBooks, .manageStudents, .manageBorrowing]
        case .superAdmin:
            return Permission.allCases
        }
    }
}

// MARK: - Permission - İzinler
enum Permission: String, CaseIterable {
    case manageBooks = "manageBooks"
    case manageStudents = "manageStudents"
    case manageBorrowing = "manageBorrowing"
    case manageAdmins = "manageAdmins"
    case manageSettings = "manageSettings"
    
    var displayName: String {
        switch self {
        case .manageBooks:
            return "Kitap Yönetimi"
        case .manageStudents:
            return "Öğrenci Yönetimi"
        case .manageBorrowing:
            return "Ödünç İşlemleri"
        case .manageAdmins:
            return "Admin Yönetimi"
        case .manageSettings:
            return "Sistem Ayarları"
        }
    }
}
