//
//  BookEditViewModel.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 18.12.2025.
//

import Foundation
import Combine
import SwiftUI

@MainActor
class BookEditViewModel: ObservableObject {
    
    // Form Alanları
    @Published var title: String = ""
    @Published var author: String = ""
    @Published var isbn: String = ""
    @Published var publisher: String = ""
    @Published var editor: String = ""
    @Published var category: String = ""
    @Published var description: String = ""
    
    // Durum Yönetimi
    @Published var isLoading = false
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    
    private let firebaseService = FirebaseService.shared
    private let networkManager = NetworkManager.shared
    private var cancellables = Set<AnyCancellable>()
    private var originalBookId: String?
    
    // Kitap verilerini yükle
    func initialize(with book: BookTemplate) {
        self.originalBookId = book.id
        self.title = book.title
        self.author = book.author
        self.isbn = book.isbn
        self.publisher = book.publisher
        self.editor = book.editor
        self.category = book.category
        self.description = book.description
    }
    
    // Validasyon
    var isFormValid: Bool {
        return !title.trimmed.isEmpty &&
               !author.trimmed.isEmpty &&
               !isbn.trimmed.isEmpty &&
               !publisher.trimmed.isEmpty
    }
    
    // Güncelleme İşlemi
    func updateBook(completion: @escaping (BookTemplate?) -> Void) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Düzenleme için internet gereklidir.")
            return
        }
        
        guard let bookId = originalBookId else {
            showAlert(title: "Hata", message: "Kitap ID'si bulunamadı.")
            return
        }
        
        isLoading = true
        
        // Güncellenmiş nesneyi oluştur
        let updatedBook = BookTemplate(
            title: title.trimmed,
            author: author.trimmed,
            isbn: isbn.trimmed,
            publisher: publisher.trimmed,
            editor: editor.trimmed,
            category: category.trimmed,
            description: description.trimmed
        )
        // ID'yi manuel set etmemiz gerekebilir çünkü init yeni oluşturuyor
        var finalBook = updatedBook
        finalBook.id = bookId
        
        firebaseService.updateBookTemplate(finalBook)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] result in
                    self?.isLoading = false
                    if case .failure(let error) = result {
                        self?.showAlert(title: "Güncelleme Hatası", message: error.localizedDescription)
                    }
                },
                receiveValue: { [weak self] _ in
                    // Başarılı
                    completion(finalBook)
                }
            )
            .store(in: &cancellables)
    }
    
    private func showAlert(title: String, message: String) {
        self.alertTitle = title
        self.alertMessage = message
        self.showAlert = true
    }
}
