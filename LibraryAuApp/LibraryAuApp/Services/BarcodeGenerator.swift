//
//  BarcodeGenerator.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 11.09.2025.
//

import Foundation

// MARK: - BarcodeGenerator
// Promptta belirtilen akıllı barkod oluşturma sistemini uygular
class BarcodeGenerator {
    
    // MARK: - Barkod Oluşturma Ana Fonksiyonu
    /// Kitap kopyaları için akıllı barkod oluşturur
    /// - Parameters:
    ///   - bookId: Kitap şablonu ID'si (numerik kısım için)
    ///   - isbn: Orijinal ISBN numarası
    ///   - copyCount: Oluşturulacak kopya sayısı
    ///   - existingCopies: Var olan kopyalar (kopya numarası belirlemek için)
    /// - Returns: Oluşturulan BookCopy dizisi
    static func createBookCopies(
        bookId: Int,
        isbn: String,
        copyCount: Int,
        existingCopies: [BookCopy] = [],
        bookTemplateId: String
    ) -> [BookCopy] {
        
        var copies: [BookCopy] = []
        let startingCopyNumber = getNextCopyNumber(from: existingCopies)
        
        for i in 0..<copyCount {
            let copyNumber = startingCopyNumber + i
            
            // Format: LIB + 001 (Kitap ID) + 001 (Kopya No) -> Örn: LIB001001
            let barcode = generateLIBBarcode(bookId: bookId, copyNumber: copyNumber)
            
            let copy = BookCopy(
                bookId: bookId,  // ← Burada bookId kullan
                barcode: barcode,
                copyNumber: copyNumber,
                bookTemplateId: bookTemplateId
            )
            
            copies.append(copy)
        }
        
        return copies
    }
    
    
    // MARK: - LIB Barkod Formatı Oluşturma
    /// LIB formatında barkod oluşturur: LIB[KitapID(3 haneli)][KopyaNumarası(3 haneli)]
    /// - Parameters:
    ///   - bookId: Kitap ID'si
    ///   - copyNumber: Kopya numarası
    /// - Returns: LIB formatında barkod string'i
    static func generateLIBBarcode(bookId: Int, copyNumber: Int) -> String {
        return "LIB\(String(format: "%03d", bookId))\(String(format: "%03d", copyNumber))"
    }
    
    // MARK: - Sonraki Kopya Numarası Bulma
    /// Var olan kopyalardan sonraki kopya numarasını belirler
    /// - Parameter existingCopies: Var olan kopyalar
    /// - Returns: Sonraki kullanılabilir kopya numarası
    static func getNextCopyNumber(from copies: [BookCopy]) -> Int {
        guard let lastCopy = copies.max(by: { $0.copyNumber < $1.copyNumber }) else {
            return 1
        }
        return lastCopy.copyNumber + 1
    }
    
    // MARK: - Barkod Validasyon
    /// Barkodun geçerli olup olmadığını kontrol eder
    /// - Parameter barcode: Kontrol edilecek barkod
    /// - Returns: Geçerli ise true
    static func isValidBarcode(_ barcode: String) -> Bool {
        // ISBN formatı kontrol (çeşitli ISBN formatları desteklenir)
        if isValidISBN(barcode) {
            return true
        }
        
        // LIB formatı kontrol: LIB + 3 haneli kitap ID + 3 haneli kopya numarası = 9 karakter
        if barcode.hasPrefix("LIB") && barcode.count == 9 {
            let numericPart = String(barcode.dropFirst(3)) // "LIB" kısmını at
            return numericPart.allSatisfy { $0.isNumber } && numericPart.count == 6
        }
        
        return false
    }
    
    // MARK: - ISBN Validasyon
    /// ISBN formatını kontrol eder (ISBN-10 ve ISBN-13 desteklenir)
    /// - Parameter isbn: Kontrol edilecek ISBN
    /// - Returns: Geçerli ise true
    private static func isValidISBN(_ isbn: String) -> Bool {
        // ISBN'den tire ve boşlukları temizle
        let cleanISBN = isbn.replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")
        
        // ISBN-13 kontrolü (978 veya 979 ile başlar)
        if cleanISBN.count == 13 {
            return cleanISBN.hasPrefix("978") || cleanISBN.hasPrefix("979")
        }
        
        // ISBN-10 kontrolü (10 haneli)
        if cleanISBN.count == 10 {
            return cleanISBN.allSatisfy { $0.isNumber || $0 == "X" }
        }
        
        return false
    }
    
    // MARK: - Barkod Parsing
    /// Barkoddan kitap ID ve kopya numarası çıkarır (LIB formatı için)
    /// - Parameter barcode: Parse edilecek barkod
    /// - Returns: (bookId, copyNumber) tuple'ı veya nil
    static func parseLIBBarcode(_ barcode: String) -> (bookId: Int, copyNumber: Int)? {
        guard barcode.hasPrefix("LIB"), barcode.count == 9 else { return nil }
        
        let numbers = barcode.dropFirst(3) // "LIB" kısmını at
        guard let bookId = Int(numbers.prefix(3)),
              let copyNum = Int(numbers.suffix(3)) else {
            return nil
        }
        
        return (bookId: bookId, copyNumber: copyNum)
    }
    
    // MARK: - Demo/Test Verileri
    /// Test amaçlı örnek barkodlar oluşturur
    static func generateSampleBarcodes() -> [String] {
        return [
            "LIB001001",
            "LIB001002",
            "LIB002001",
            "LIB050001"
        ]
    }
}

// MARK: - String Extension - Padding Yardımcısı
extension String {
    /// String'i belirtilen uzunlukta sıfırlarla doldurur
    /// - Parameter length: Hedef uzunluk
    /// - Returns: Doldurulmuş string
    func padded(to length: Int) -> String {
        return String(repeating: "0", count: max(0, length - count)) + self
    }
}

// MARK: - BarcodeError - Barkod Hataları
enum BarcodeError: Error, LocalizedError {
    case invalidFormat
    case duplicateBarcode
    case invalidISBN
    case invalidCopyCount
    
    var errorDescription: String? {
        switch self {
        case .invalidFormat:
            return "Geçersiz barkod formatı"
        case .duplicateBarcode:
            return "Bu barkod zaten mevcut"
        case .invalidISBN:
            return "Geçersiz ISBN numarası"
        case .invalidCopyCount:
            return "Kopya sayısı 1'den az olamaz"
        }
    }
}
