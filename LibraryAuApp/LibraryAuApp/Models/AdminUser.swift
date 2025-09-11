//
//  AdminUser.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 10.09.2025.
//

import Foundation
import FirebaseFirestore



// MARK: - AdminUser Model
// Admin ve Süper Admin kullanıcılarını temsil eder
struct AdminUser: Codable, Identifiable {
    @DocumentID var id: String?
    let email: String
    let displayName: String
    let createdAt: Timestamp
    var isApproved: Bool         // Süper admin onayı aldı mı?
    let isSuperAdmin: Bool       // Süper admin yetkisi var mı?
    
    init(email: String, displayName: String, isSuperAdmin: Bool = false) {
        self.email = email
        self.displayName = displayName
        self.isSuperAdmin = isSuperAdmin
        self.isApproved = isSuperAdmin // Süper adminler otomatik onaylı
        self.createdAt = Timestamp()
    }
}

// MARK: - AdminUser Extension - Yardımcı İşlevler
extension AdminUser {
    
    // Kullanıcı rolü string olarak
    var roleText: String {
        return isSuperAdmin ? "Süper Admin" : "Admin"
    }
    
    // Onay durumu string olarak
    var approvalStatusText: String {
        if isSuperAdmin {
            return "Aktif" // Süper adminler her zaman aktif
        }
        return isApproved ? "Onaylandı" : "Onay Bekliyor"
    }
    
    // Aktif kullanıcı mı?
    var isActive: Bool {
        return isSuperAdmin || isApproved
    }
    
    // Onay bekleyen admin mi?
    var isPendingApproval: Bool {
        return !isSuperAdmin && !isApproved
    }
    
    // Email validasyonu
    var hasValidEmail: Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    // Görüntüleme metni
    var displayText: String {
        return "\(displayName) (\(roleText))"
    }
}
