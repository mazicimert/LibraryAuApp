//
//  BookTemplate.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 10.09.2025.
//

import Foundation
import FirebaseFirestore


// MARK: - BookTemplate Model
// Kitap şablonu - Bir kitabın genel bilgilerini temsil eder
struct BookTemplate: Codable, Identifiable {
    @DocumentID var id: String?
    let title: String
    let author: String
    let isbn: String
    let publisher: String
    let editor: String
    let category: String
    let description: String
    let createdAt: Timestamp
    var isDeleted: Bool
    var deletedAt: Timestamp?
    
    init(title: String, author: String, isbn: String, publisher: String,
         editor: String = "", category: String = "", description: String = "") {
        self.title = title
        self.author = author
        self.isbn = isbn
        self.publisher = publisher
        self.editor = editor
        self.category = category
        self.description = description
        self.createdAt = Timestamp()
        // Varsayılan değerler
        self.isDeleted = false
        self.deletedAt = nil
    }
}

// MARK: - JSON Parsing için BookData
// JSON dosyasından kitap verilerini almak için
struct BookData: Codable {
    let title: String
    let author: String
    let isbn: String
    let publisher: String
    let editor: String
    let category: String
    let description: String
    let copyCount: Int
    
    private enum CodingKeys: String, CodingKey {
        case title = "BAŞLIK"
        case author = "YAZAR"
        case isbn = "ISBN NUMARASI"
        case publisher = "YAYINEVİ"
        case editor = "EDİTÖR"
        case category = "CATEGORY"
        case description = "DESCRIPTION"
        case copyCount = "COPY_COUNT"
    }
    
    // BookData'dan BookTemplate'e dönüştürme
    func toBookTemplate() -> BookTemplate {
        return BookTemplate(
            title: title,
            author: author,
            isbn: isbn,
            publisher: publisher,
            editor: editor,
            category: category,
            description: description
        )
    }
}
