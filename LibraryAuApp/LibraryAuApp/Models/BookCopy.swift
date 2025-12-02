//
//  BookCopy.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 10.09.2025.
//

import Foundation
import FirebaseFirestore


// MARK: - BookCopy Model
// Fiziksel kitap kopyası - Her kitapın fiziksel örneğini temsil eder
struct BookCopy: Codable, Identifiable {
    @DocumentID var id: String?
    let bookId: Int              // Kitabın sıra numarası
    let barcode: String          // ISBN veya LIB formatında benzersiz kod
    let copyNumber: Int          // Kopya numarası (1, 2, 3...)
    var isAvailable: Bool        // Müsait mi? (ödünç verilebilir mi?)
    let bookTemplateId: String   // Bağlı olduğu kitap şablonunun ID'si
    let createdAt: Timestamp
    var isDeleted: Bool
    var deletedAt: Timestamp?
    
    init(bookId: Int, barcode: String, copyNumber: Int, bookTemplateId: String) {
        self.bookId = bookId
        self.barcode = barcode
        self.copyNumber = copyNumber
        self.isAvailable = true  // Yeni kopya varsayılan olarak müsait
        self.bookTemplateId = bookTemplateId
        self.createdAt = Timestamp()
        // Varsayılan değerler
        self.isDeleted = false
        self.deletedAt = nil
    }
}

// MARK: - BookCopy Extension - Yardımcı İşlevler
extension BookCopy {
    
    // Kopyanın durumunu string olarak döndürür
    var statusText: String {
        return isAvailable ? "Müsait" : "Ödünçte"
    }
    
    // Durum rengi için
    var statusColor: String {
        return isAvailable ? "green" : "red"
    }
    
    // Barkod tipini belirler (ISBN mi LIB formatı mı?)
    var barcodeType: BarcodeType {
        return barcode.hasPrefix("LIB") ? .lib : .isbn
    }
    
    // Barkod görüntüleme formatı
    var displayBarcode: String {
        return barcodeType == .lib ? barcode : "ISBN: \(barcode)"
    }
}

// MARK: - BarcodeType Enum
enum BarcodeType {
    case isbn    // Orijinal ISBN barkodu
    case lib     // Sistem tarafından oluşturulan LIB barkodu
    
    var description: String {
        switch self {
        case .isbn:
            return "ISBN Barkodu"
        case .lib:
            return "Kütüphane Barkodu"
        }
    }
}
