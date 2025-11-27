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
        
        if existingCopies.isEmpty && copyCount == 1 {
            // Hiç kopya yok ve sadece 1 tane eklenecek
            return "Tek kopya olduğu için ISBN barkodu kullanılacak: \(bookTemplate.isbn)"
        } else if existingCopies.isEmpty && copyCount > 1 {
            // Hiç kopya yok ve birden fazla eklenecek
            return "Birden fazla kopya eklediğiniz için tüm kopyalar LIB formatında olacak (LIB + Kitap ID + Kopya Numarası)"
        } else if totalCopies == 1 {
            // Mevcut kopya yok, yeni 1 kopya eklenecek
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
        
        // Mevcut kopyalardan bookId'yi al, yoksa 0 kullan (gerçek ID sonra alınacak)
        let bookId: Int
        if let firstCopy = existingCopies.first {
            bookId = firstCopy.bookId
        } else {
            // Hiç kopya yoksa, önizleme için placeholder ID kullan
            bookId = 0 // Gerçek ID, addCopies sırasında Firebase'den alınacak
        }
        
        let startingCopyNumber = getNextCopyNumber()
        var previews: [BarcodePreview] = []
        
        
        for i in 0..<copyCount {
            let copyNumber = startingCopyNumber + i
            let barcode: String
            let barcodeType: BarcodeType
            
            // Barkod tipini belirle
            let totalAfterAddition = existingCopies.count + copyCount
            
            if existingCopies.isEmpty && copyCount == 1 {
                // Hiç kopya yok ve sadece 1 eklenecek: ISBN kullan
                barcode = bookTemplate.isbn
                barcodeType = .isbn
            } else if totalAfterAddition == 1 {
                // Tek kopya: ISBN kullan
                barcode = bookTemplate.isbn
                barcodeType = .isbn
            } else {
                // Çoklu kopya: LIB formatı kullan
                if bookId == 0 {
                    // Placeholder gösterimi
                    barcode = "LIB???\(String(format: "%03d", copyNumber))"
                } else {
                    barcode = "LIB\(String(format: "%03d", bookId))\(String(format: "%03d", copyNumber))"
                }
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
            // Placeholder barkodları kontrol etme
            if !barcode.contains("???") && existingBarcodes.contains(barcode) {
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
        
        isAddingCopies = true
        
        // Eğer hiç kopya yoksa, yeni bookId almalıyız
        if existingCopies.isEmpty {
            // Yeni bookId'yi Firebase'den al
            firebaseService.getNextBookId()
                .receive(on: DispatchQueue.main)
                .sink(
                    receiveCompletion: { [weak self] result in
                        if case .failure(let error) = result {
                            self?.isAddingCopies = false
                            self?.showAlert(
                                title: "Hata",
                                message: "BookId alınamadı: \(error.localizedDescription)"
                            )
                            completion(false)
                        }
                    },
                    receiveValue: { [weak self] nextBookId in
                        guard let self = self else { return }
                        
                        print("📊 Yeni bookId alındı: \(nextBookId)")
                        
                        // Kopyaları yeni bookId ile oluştur
                        let newCopies = BarcodeGenerator.createBookCopies(
                            bookId: nextBookId,
                            isbn: bookTemplate.isbn,
                            copyCount: self.copyCount,
                            existingCopies: [],
                            bookTemplateId: bookTemplateId
                        )
                        
                        // Firebase'e ekle
                        self.addCopiesToFirebase(newCopies, completion: completion)
                    }
                )
                .store(in: &cancellables)
        } else {
            // Mevcut kopyalardan bookId'yi al
            guard let bookId = existingCopies.first?.bookId else {
                isAddingCopies = false
                showAlert(title: "Hata", message: "BookId bulunamadı")
                completion(false)
                return
            }
            
            print("📊 Mevcut bookId kullanılıyor: \(bookId)")
            
            // Kopyaları mevcut bookId ile oluştur
            let newCopies = BarcodeGenerator.createBookCopies(
                bookId: bookId,
                isbn: bookTemplate.isbn,
                copyCount: copyCount,
                existingCopies: existingCopies,
                bookTemplateId: bookTemplateId
            )
            
            // Firebase'e ekle
            addCopiesToFirebase(newCopies, completion: completion)
        }
    }
    
    // MARK: - Helper: Add Copies to Firebase
    private func addCopiesToFirebase(_ copies: [BookCopy], completion: @escaping (Bool) -> Void) {
        let addPublishers = copies.map { copy in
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
