//
//  BorrowedBook.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 10.09.2025.
//

import Foundation
import FirebaseFirestore


// MARK: - BorrowedBook Model
// Ödünç alınan kitap işlemlerini temsil eder
struct BorrowedBook: Codable, Identifiable {
    @DocumentID var id: String?
    let bookCopyId: String       // Ödünç alınan kopyanın ID'si
    let studentId: String        // Öğrencinin ID'si
    let borrowDate: Timestamp    // Ödünç alma tarihi
    let dueDate: Timestamp       // İade edilmesi gereken tarih
    var returnDate: Timestamp?   // Gerçek iade tarihi (nil ise henüz iade edilmedi)
    var isReturned: Bool         // İade edildi mi?
    
    init(bookCopyId: String, studentId: String, borrowDays: Int = 14) {
        self.bookCopyId = bookCopyId
        self.studentId = studentId
        self.borrowDate = Timestamp()
        
        // Varsayılan ödünç süresi 14 gün
        let dueDateCalendar = Calendar.current.date(byAdding: .day, value: borrowDays, to: Date()) ?? Date()
        self.dueDate = Timestamp(date: dueDateCalendar)
        
        self.returnDate = nil
        self.isReturned = false
    }
}

// MARK: - BorrowedBook Extension - Yardımcı İşlevler
extension BorrowedBook {
    
    // Gecikme durumu kontrolü
    var isOverdue: Bool {
        guard !isReturned else { return false }
        return Date() > dueDate.dateValue()
    }
    
    // Gecikme gün sayısı
    var overdueDays: Int {
        guard isOverdue else { return 0 }
        let calendar = Calendar.current
        let today = Date()
        let due = dueDate.dateValue()
        return calendar.dateComponents([.day], from: due, to: today).day ?? 0
    }
    
    // Durum metni
    var statusText: String {
        if isReturned {
            return "İade Edildi"
        } else if isOverdue {
            return "Süresi Geçti (\(overdueDays) gün)"
        } else {
            return "Ödünçte"
        }
    }
    
    // Durum rengi
    var statusColor: String {
        if isReturned {
            return "green"
        } else if isOverdue {
            return "red"
        } else {
            return "blue"
        }
    }
    
    // Kalan gün sayısı (pozitif değer)
    var remainingDays: Int {
        guard !isReturned else { return 0 }
        let calendar = Calendar.current
        let today = Date()
        let due = dueDate.dateValue()
        let days = calendar.dateComponents([.day], from: today, to: due).day ?? 0
        return max(0, days)
    }
    
    // Tarih formatlaması için yardımcı
    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter
    }
    
    // Ödünç alma tarihi string
    var borrowDateText: String {
        return dateFormatter.string(from: borrowDate.dateValue())
    }
    
    // Teslim tarihi string
    var dueDateText: String {
        return dateFormatter.string(from: dueDate.dateValue())
    }
    
    // İade tarihi string (varsa)
    var returnDateText: String? {
        guard let returnDate = returnDate else { return nil }
        return dateFormatter.string(from: returnDate.dateValue())
    }
    
    // Gecikme durumu için emoji
    var statusEmoji: String {
        if isReturned {
            return "✅"
        } else if isOverdue {
            return "⏰"
        } else {
            return "📖"
        }
    }
}

// MARK: - BorrowingRule - İş Kuralları
struct BorrowingRule {
    static let maxBooksPerStudent = 3    // Öğrenci başına maksimum kitap sayısı
    static let defaultBorrowDays = 14    // Varsayılan ödünç süresi (gün)
    static let warningDaysBeforeDue = 2  // Uyarı için kalan gün sayısı
    
    // Öğrencinin yeni kitap alabilir mi kontrolü
    static func canBorrowBook(currentBorrowCount: Int) -> Bool {
        return currentBorrowCount < maxBooksPerStudent
    }
    
    // Öğrencinin aynı kitaptan alabileceği kontrol (BookTemplate bazlı)
    static func canBorrowSameBook(studentBorrowedBooks: [BorrowedBook], targetBookTemplateId: String, allBookCopies: [BookCopy]) -> Bool {
        // Öğrencinin şu an ödünçte olan kitaplarını al
        let activeBorrowedCopyIds = studentBorrowedBooks
            .filter { !$0.isReturned }
            .map { $0.bookCopyId }
        
        // Bu kopyaların hangi kitap şablonlarına ait olduğunu bul
        let borrowedTemplateIds = allBookCopies
            .filter { activeBorrowedCopyIds.contains($0.id ?? "") }
            .map { $0.bookTemplateId }
        
        // Hedef kitap şablonu zaten ödünçte mi kontrol et
        return !borrowedTemplateIds.contains(targetBookTemplateId)
    }
}
