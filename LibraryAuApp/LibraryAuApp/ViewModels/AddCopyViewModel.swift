//
//  AddCopyViewModel.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 6.10.2025.
//

import Foundation
import Combine


// MARK: - AddCopyViewModel
@MainActor
class AddCopyViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var copyCount = 1
    @Published var isAddingCopies = false
    @Published var showAlert = false
    @Published var alertTitle = ""
    @Published var alertMessage = ""
    @Published var validationErrors: [String] = []
    @Published var previewBarcodes: [BarcodePreview] = []
    
    // MARK: - Private Properties
    private var bookTemplate: BookTemplate?
    private var existingCopies: [BookCopy] = []
    private let firebaseService = FirebaseService.shared
    private let networkManager = NetworkManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    var isFormValid: Bool {
        return validationErrors.isEmpty && copyCount > 0 && networkManager.isOnline
    }
    
    var barcodeFormatDescription: String {
        guard let bookTemplate = bookTemplate else { return "" }
        
        let totalCopies = existingCopies.count + copyCount
        let hasExistingISBNOnly = existingCopies.count == 1 &&
        existingCopies.first?.barcodeType == .isbn
        
        if totalCopies == 1 {
            return "Tek kopya olduğu için ISBN barkodu kullanılacak: \(bookTemplate.isbn)"
        } else if hasExistingISBNOnly {
            return "Mevcut ISBN kopyası LIB formatına dönüştürülecek, yeni kopyalar LIB formatında olacak"
        } else {
            return "LIB formatında barkodlar oluşturulacak (LIB + Kitap ID + Kopya Numarası)"
        }
    }
    
    // MARK: - Setup
    func setup(bookTemplate: BookTemplate, existingCopies: [BookCopy]) {
        self.bookTemplate = bookTemplate
        self.existingCopies = existingCopies
        updatePreviewBarcodes()
        validateForm()
        
        
    }
    
    // MARK: - Preview Barcodes
    func updatePreviewBarcodes() {
        guard let bookTemplate = bookTemplate else {
            previewBarcodes = []
            return
        }
        
        // Mevcut kopyalardan bookId'yi al
        let bookId: Int
        if let firstCopy = existingCopies.first {
            bookId = firstCopy.bookId  // ← Mevcut kopyadan al
        } else {
            // Hiç kopya yoksa, yeni ID gerekli (bu durumda AddCopyView kullanılmamalı)
            bookId = 1
        }
        
        let startingCopyNumber = getNextCopyNumber()
        var previews: [BarcodePreview] = []
        
        
        for i in 0..<copyCount {
            let copyNumber = startingCopyNumber + i
            let barcode: String
            let barcodeType: BarcodeType
            
            // Barkod tipini belirle
            let totalAfterAddition = existingCopies.count + copyCount
            
            if totalAfterAddition == 1 {
                // Tek kopya: ISBN kullan
                barcode = bookTemplate.isbn
                barcodeType = .isbn
            } else {
                // Çoklu kopya: LIB formatı kullan
                barcode = "LIB\(String(format: "%03d", bookId))\(String(format: "%03d", copyNumber))"
                barcodeType = .lib
            }
            
            previews.append(BarcodePreview(
                barcode: barcode,
                copyNumber: copyNumber,
                barcodeType: barcodeType
            ))
        }
        
        previewBarcodes = previews
    }
    
    private func getNextCopyNumber() -> Int {
        guard !existingCopies.isEmpty else { return 1 }
        let maxCopyNumber = existingCopies.map { $0.copyNumber }.max() ?? 0
        return maxCopyNumber + 1
    }
    
    // MARK: - Validation
    func validateForm() {
        validationErrors.removeAll()
        
        if copyCount <= 0 {
            validationErrors.append("Kopya sayısı 1'den az olamaz")
        }
        
        if copyCount > 10 {
            validationErrors.append("Tek seferde en fazla 10 kopya ekleyebilirsiniz")
        }
        
        if !networkManager.isOnline {
            validationErrors.append("İnternet bağlantısı gereklidir")
        }
        
        guard let bookTemplate = bookTemplate else {
            validationErrors.append("Kitap bilgisi eksik")
            return
        }
        
        if bookTemplate.isbn.isEmpty {
            validationErrors.append("Kitabın ISBN bilgisi eksik")
        }
        
        // Barkod çakışması kontrolü
        let previewBarcodes = self.previewBarcodes.map { $0.barcode }
        let existingBarcodes = existingCopies.map { $0.barcode }
        
        for barcode in previewBarcodes {
            if existingBarcodes.contains(barcode) {
                validationErrors.append("Barkod çakışması: \(barcode)")
            }
        }
    }
    
    // MARK: - Add Copies
    func addCopies(
        for bookTemplate: BookTemplate,
        existingCopies: [BookCopy],
        completion: @escaping (Bool) -> Void
    ) {
        guard isFormValid else {
            completion(false)
            return
        }
        
        guard let bookTemplateId = bookTemplate.id, !bookTemplateId.isEmpty else {
            showAlert(title: "Hata", message: "Kitap ID'si bulunamadı")
            completion(false)
            return
        }
        
        // Mevcut kopyalardan bookId'yi al
        guard let bookId = existingCopies.first?.bookId else {
            showAlert(title: "Hata", message: "Mevcut kopyalar bulunamadı")
            completion(false)
            return
        }
        
        isAddingCopies = true

        
        
        // Kopyaları oluştur
        let newCopies = BarcodeGenerator.createBookCopies(
            bookId: bookId,
            isbn: bookTemplate.isbn,
            copyCount: copyCount,
            existingCopies: existingCopies,
            bookTemplateId: bookTemplateId
        )
        
        // Firebase'e ekle
        let addPublishers = newCopies.map { copy in
            firebaseService.addBookCopy(copy)
        }
        
        Publishers.MergeMany(addPublishers)
            .collect()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completionResult in
                    self?.isAddingCopies = false
                    
                    if case .failure(let error) = completionResult {
                        self?.showAlert(
                            title: "Ekleme Hatası",
                            message: "Kopyalar eklenirken hata oluştu: \(error.localizedDescription)"
                        )
                        completion(false)
                    }
                },
                receiveValue: { [weak self] _ in
                    // Başarılı ekleme
                    self?.showAlert(
                        title: "Başarılı",
                        message: "\(self?.copyCount ?? 0) kopya başarıyla eklendi"
                    )
                    completion(true)
                }
            )
            .store(in: &cancellables)
    }
    
    // MARK: - Alert
    private func showAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }
}
