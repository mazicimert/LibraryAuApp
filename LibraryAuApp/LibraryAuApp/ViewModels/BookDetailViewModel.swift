//
//  BookDetailViewModel.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 1.10.2025.
//

import SwiftUI
import Combine

// MARK: - BookDetailViewModel
@MainActor
class BookDetailViewModel: ObservableObject {
    @Published var bookCopies: [BookCopy] = []
    @Published var isLoading = false
    @Published var showAlert = false
    @Published var alertTitle = ""
    @Published var alertMessage = ""
    
    private let firebaseService = FirebaseService.shared
    private let networkManager = NetworkManager.shared
    private let authService = AuthenticationService.shared
    
    private var cancellables = Set<AnyCancellable>()

    
    var showLoadingIndicator: Bool {
        return isLoading
    }
    
    var availableCopiesCount: Int {
        return bookCopies.filter { $0.isAvailable }.count
    }
    
    var borrowedCopiesCount: Int {
        return bookCopies.filter { !$0.isAvailable }.count
    }
    
    func loadBookCopies(for bookTemplateId: String) {
        guard networkManager.isOnline else {
            // Offline durumunda cache'ten yükle
            return
        }
        
        isLoading = true
        
        firebaseService.fetchBookCopies(for: bookTemplateId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Yükleme Hatası",
                            message: "Kopya bilgileri yüklenirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] copies in
                    self?.bookCopies = copies.sorted { $0.copyNumber < $1.copyNumber }
                }
            )
            .store(in: &cancellables)
    }
    
    func deleteCopy(_ copy: BookCopy) {
        guard let copyId = copy.id else { return }
        
        firebaseService.deleteBookCopy(id: copyId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Silme Hatası",
                            message: "Kopya silinirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    // Başarılı silme - listeyi güncelle
                    self?.bookCopies.removeAll { $0.id == copyId }
                    self?.showAlert(
                        title: "Başarılı",
                        message: "Kopya başarıyla silindi"
                    )
                }
            )
            .store(in: &cancellables)
    }
    
    private func showAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }
}
