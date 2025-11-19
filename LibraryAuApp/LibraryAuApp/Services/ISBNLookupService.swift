//
//  ISBNLookupService.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 19.11.2025.
//

import Foundation
import Combine

// MARK: - Book Info Models
struct GoogleBooksResponse: Codable {
    let items: [GoogleBookItem]?
    let totalItems: Int
}

struct GoogleBookItem: Codable {
    let volumeInfo: GoogleBookVolumeInfo
}

struct GoogleBookVolumeInfo: Codable {
    let title: String?
    let authors: [String]?
    let publisher: String?
    let publishedDate: String?
    let description: String?
    let categories: [String]?
    let industryIdentifiers: [IndustryIdentifier]?
    
    struct IndustryIdentifier: Codable {
        let type: String
        let identifier: String
    }
}

// MARK: - ISBN Lookup Service
class ISBNLookupService {
    
    static let shared = ISBNLookupService()
    
    private init() {}
    
    // MARK: - Google Books API
    /// Google Books API ile ISBN'den kitap bilgilerini çek
    func fetchBookInfo(isbn: String) -> AnyPublisher<BookInfo?, Error> {
        // ISBN'i temizle
        let cleanISBN = isbn.replacingOccurrences(of: "-", with: "")
                           .trimmingCharacters(in: .whitespacesAndNewlines)
        
        // API URL
        let urlString = "https://www.googleapis.com/books/v1/volumes?q=isbn:\(cleanISBN)"
        
        guard let url = URL(string: urlString) else {
            return Fail(error: URLError(.badURL)).eraseToAnyPublisher()
        }
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: GoogleBooksResponse.self, decoder: JSONDecoder())
            .map { response -> BookInfo? in
                guard let item = response.items?.first else {
                    return nil
                }
                
                return self.parseBookInfo(from: item.volumeInfo, isbn: cleanISBN)
            }
            .catch { error -> AnyPublisher<BookInfo?, Error> in
                print("❌ Google Books API hatası: \(error.localizedDescription)")
                // Hata durumunda Open Library'yi dene
                return self.fetchBookInfoFromOpenLibrary(isbn: cleanISBN)
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Open Library API (Fallback)
    /// Open Library API ile ISBN'den kitap bilgilerini çek (yedek)
    private func fetchBookInfoFromOpenLibrary(isbn: String) -> AnyPublisher<BookInfo?, Error> {
        let urlString = "https://openlibrary.org/api/books?bibkeys=ISBN:\(isbn)&format=json&jscmd=data"
        
        guard let url = URL(string: urlString) else {
            return Fail(error: URLError(.badURL)).eraseToAnyPublisher()
        }
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .tryMap { data -> BookInfo? in
                guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let bookData = json["ISBN:\(isbn)"] as? [String: Any] else {
                    return nil
                }
                
                let title = bookData["title"] as? String
                let authors = (bookData["authors"] as? [[String: Any]])?.compactMap { $0["name"] as? String }
                let publishers = (bookData["publishers"] as? [[String: Any]])?.compactMap { $0["name"] as? String }
                
                return BookInfo(
                    title: title,
                    author: authors?.joined(separator: ", "),
                    publisher: publishers?.first,
                    description: nil,
                    category: nil,
                    publishedDate: nil
                )
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Parse Helper
    private func parseBookInfo(from volumeInfo: GoogleBookVolumeInfo, isbn: String) -> BookInfo {
        return BookInfo(
            title: volumeInfo.title,
            author: volumeInfo.authors?.joined(separator: ", "),
            publisher: volumeInfo.publisher,
            description: volumeInfo.description,
            category: volumeInfo.categories?.first,
            publishedDate: volumeInfo.publishedDate
        )
    }
}

// MARK: - Book Info Model
struct BookInfo {
    let title: String?
    let author: String?
    let publisher: String?
    let description: String?
    let category: String?
    let publishedDate: String?
    
    var isValid: Bool {
        return title != nil || author != nil
    }
}

