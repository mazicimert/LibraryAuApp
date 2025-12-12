//
//  Student.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 10.09.2025.
//

import Foundation
import FirebaseFirestore


// MARK: - Student Model
// Öğrenci bilgilerini temsil eder
struct Student: Codable, Identifiable {
    @DocumentID var id: String?
    let name: String
    let surname: String
    let studentNumber: String    // Benzersiz öğrenci numarası
    let email: String
    let createdAt: Timestamp
    var isDeleted: Bool
    var deletedAt: Timestamp?
    
    init(name: String, surname: String, studentNumber: String, email: String) {
        self.name = name
        self.surname = surname
        self.studentNumber = studentNumber
        self.email = email
        self.createdAt = Timestamp()
        // Varsayılan değerler
        self.isDeleted = false
        self.deletedAt = nil
    }
}

// MARK: - Student Extension - Yardımcı İşlevler
extension Student {
    
    // Tam adı döndürür
    var fullName: String {
        return "\(name) \(surname)"
    }
    
    // Öğrenci arama için (isim, soyisim, numara bazlı)
    func matches(searchTerm: String) -> Bool {
        let term = searchTerm.lowercased()
        return name.lowercased().contains(term) ||
        surname.lowercased().contains(term) ||
        studentNumber.lowercased().contains(term) ||
        fullName.lowercased().contains(term) ||
        email.lowercased().contains(term)
    }
    
    // Validasyon kontrolü
    var isValid: Bool {
        return !name.isEmpty &&
        !surname.isEmpty &&
        !studentNumber.isEmpty &&
        studentNumber.count >= 3  // Minimum 3 haneli numara
        !email.isEmpty 
    }
    
    // Görüntüleme için formatted text
    var displayText: String {
        return "\(fullName) - \(studentNumber)"
    }
}
