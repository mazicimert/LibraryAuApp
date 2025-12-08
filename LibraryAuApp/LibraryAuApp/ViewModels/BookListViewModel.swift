//
//  BookListViewModel.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 25.09.2025.
//


import Foundation
import Combine
import SwiftUI

// MARK: - BookListViewModel
// Kitap listesi ve kitap yönetimi işlemlerini yöneten ViewModel
@MainActor
class BookListViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var bookTemplates: [BookTemplate] = []
    @Published var filteredBooks: [BookTemplate] = []
    @Published var searchText = ""
    @Published var selectedCategory = "Tümü"
    @Published var isLoading = false
    @Published var loadingState: LoadingState = .idle
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    
    
    // Add book properties
    @Published var showAddBookSheet = false
    @Published var isFetchingBookInfo = false
    @Published var newBookTitle = ""
    @Published var newBookAuthor = ""
    @Published var newBookISBN = ""
    @Published var newBookPublisher = ""
    @Published var newBookEditor = ""
    @Published var newBookCategory = ""
    @Published var newBookDescription = ""
    @Published var isAddingBook = false
    @Published var nextBookId: Int = 1
    
    // Silme işlemi için yeni propertyler
    @Published var pendingDeleteBookId: String? = nil
    @Published var pendingDeleteBookTitle: String? = nil
    
    @Published var showAddBookAlert = false
    @Published var addBookAlertMessage = ""
    @Published var addBookAlertTitle = ""

    
    // MARK: - Private Properties
    private let firebaseService = FirebaseService.shared
    private let networkManager = NetworkManager.shared
    private let authService = AuthenticationService.shared
    private let isbnService = ISBNLookupService.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    var categories: [String] {
        let bookCategories = bookTemplates.compactMap { $0.category }
            .filter { !$0.isEmpty }
        let uniqueCategories = Array(Set(bookCategories)).sorted()
        return ["Tümü"] + uniqueCategories
    }
    
    var canAddBooks: Bool {
        return authService.hasPermission(.manageBooks) && networkManager.isOnline
    }
    
    var isAddBookFormValid: Bool {
        return !newBookTitle.trimmed.isEmpty &&
        !newBookAuthor.trimmed.isEmpty &&
        !newBookISBN.trimmed.isEmpty &&
        !newBookPublisher.trimmed.isEmpty &&
        BarcodeGenerator.isValidBarcode(newBookISBN)
    }
    
    // MARK: - Init
    init() {
        setupBindings()
        loadBooks()
        loadNextBookId()

    }
    
    private func loadNextBookId() {
        firebaseService.getNextBookId()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] nextId in
                    self?.nextBookId = nextId
                }
            )
            .store(in: &cancellables)
    }
    
    
    // MARK: - Setup Bindings
    private func setupBindings() {
        // Search text değişikliklerini dinle
        $searchText
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] _ in
                self?.filterBooks()
            }
            .store(in: &cancellables)
        
        // Category değişikliklerini dinle
        $selectedCategory
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.filterBooks()
            }
            .store(in: &cancellables)
        
        // Network durumu değişikliklerini dinle
        networkManager.$isOnline
            .sink { [weak self] isOnline in
                if isOnline && self?.bookTemplates.isEmpty == true {
                    self?.loadBooks()
                }
            }
            .store(in: &cancellables)
    }
}

// MARK: - Data Loading
extension BookListViewModel {
    
    /// Kitapları yükle
    func loadBooks() {
        guard networkManager.isOnline else {
            print("❌ İnternet bağlantısı yok")
            loadingState = .error("İnternet bağlantısı gereklidir")
            return
        }
        
        print("📚 Kitaplar yükleniyor...")
        isLoading = true
        loadingState = .loading
        
        firebaseService.fetchBookTemplates()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    
                    if case .failure(let error) = completion {
                        print("❌ Yükleme hatası: \(error.localizedDescription)")
                        self?.loadingState = .error(error.localizedDescription)
                        self?.showAlert(
                            title: "Yükleme Hatası",
                            message: "Kitaplar yüklenirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] books in
                    self?.bookTemplates = books
                    self?.filterBooks()
                    self?.loadingState = .success
                    
                    print("✅ \(books.count) kitap başarıyla yüklendi")
                }
            )
            .store(in: &cancellables)
    }
    /// Kitapları yenile
    func refreshBooks() {
        loadBooks()
    }
}


// MARK: - Filtering & Search
extension BookListViewModel {
    
    /// Kitapları filtrele
    private func filterBooks() {
        var filtered = bookTemplates
        
        // Kategori filtresi
        if selectedCategory != "Tümü" {
            filtered = filtered.filter { $0.category == selectedCategory }
        }
        
        // Arama filtresi
        if !searchText.trimmed.isEmpty {
            let searchTerm = searchText.searchNormalized
            filtered = filtered.filter { book in
                book.title.searchNormalized.contains(searchTerm) ||
                book.author.searchNormalized.contains(searchTerm) ||
                book.isbn.searchNormalized.contains(searchTerm) ||
                book.publisher.searchNormalized.contains(searchTerm)
            }
        }
        
        filteredBooks = filtered.sorted { $0.title < $1.title }
    }
    
    /// Arama metnini temizle
    func clearSearch() {
        searchText = ""
    }
    
    /// Kategori filtresi temizle
    func clearCategoryFilter() {
        selectedCategory = "Tümü"
    }
}

// MARK: - ISBN Lookup
extension BookListViewModel {
    
    /// ISBN'den kitap bilgilerini otomatik çek
    func fetchBookInfoFromISBN(_ isbn: String) {
        guard !isbn.isEmpty else { return }
        
        // Sadece geçerli ISBN formatları için çalış
        let cleanISBN = isbn.replacingOccurrences(of: "-", with: "")
        guard cleanISBN.count == 13 || cleanISBN.count == 10 else {
            print("⚠️ Geçersiz ISBN formatı, bilgi çekilmedi")
            return
        }
        
        clearFormExceptISBN()
        
        print("📖 ISBN bilgisi çekiliyor: \(isbn)")
        isFetchingBookInfo = true
        
        isbnService.fetchBookInfo(isbn: isbn)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isFetchingBookInfo = false
                    
                    if case .failure(let error) = completion {
                        print("❌ ISBN bilgisi çekilemedi: \(error.localizedDescription)")
                        // Kullanıcıya hata gösterme (sessiz kalabilir)
                    }
                },
                receiveValue: { [weak self] bookInfo in
                    guard let self = self, let info = bookInfo, info.isValid else {
                        print("⚠️ Bu ISBN için kitap bilgisi bulunamadı")
                        
                        self?.addBookAlertTitle = "Bilgi Bulunamadı"
                        self?.addBookAlertMessage = "Bu ISBN için otomatik kitap bilgisi bulunamadı. Lütfen manuel olarak girin."
                        self?.showAddBookAlert = true
                        
                        return
                    }
                    
                    // Bilgileri forma doldur
                    if let title = info.title {
                        self.newBookTitle = title
                    }
                    
                    if let author = info.author {
                        self.newBookAuthor = author
                    }
                    
                    if let publisher = info.publisher {
                        self.newBookPublisher = publisher
                    }
                    
                    if let description = info.description {
                        self.newBookDescription = description
                    }
                    
                    if let category = info.category {
                        self.newBookCategory = category
                    }
                    
                    print("✅ Kitap bilgileri otomatik dolduruldu: \(info.title ?? "")")
                    
                    // Başarı feedback'i
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.success)
                    
                }
            )
            .store(in: &cancellables)
    }
}


// MARK: - Book Management
extension BookListViewModel {
    
    /// Yeni kitap ve kopyalarını ekle
    func addNewBookWithCopies(copyCount: Int, completion: @escaping () -> Void) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Kitap eklemek için internet bağlantısı gereklidir")
            return
        }
        
        guard authService.hasPermission(.manageBooks) else {
            showAlert(title: "Yetki Hatası", message: "Kitap ekleme yetkiniz yok")
            return
        }
        
        guard isAddBookFormValid else {
            showAlert(title: "Form Hatası", message: "Lütfen tüm zorunlu alanları doldurun")
            return
        }
        
        guard copyCount > 0 else {
            showAlert(title: "Hata", message: "En az 1 kopya oluşturmalısınız")
            return
        }
        
        isAddingBook = true
        
        // BookTemplate oluştur
        let newBook = BookTemplate(
            title: newBookTitle.trimmed,
            author: newBookAuthor.trimmed,
            isbn: newBookISBN.trimmed,
            publisher: newBookPublisher.trimmed,
            editor: newBookEditor.trimmed,
            category: newBookCategory.trimmed,
            description: newBookDescription.trimmed
        )
        
        // Önce kitap şablonunu ekle
        firebaseService.addBookTemplate(newBook)
            .flatMap { [weak self] bookTemplateId -> AnyPublisher<[String], Error> in
                guard let self = self else {
                    return Fail(error: FirebaseError.invalidData).eraseToAnyPublisher()
                }
                
                // Şimdi kopyaları oluştur
                let currentBookId = self.nextBookId
                let copies = BarcodeGenerator.createBookCopies(
                    bookId: currentBookId,
                    isbn: self.newBookISBN.trimmed,
                    copyCount: copyCount,
                    bookTemplateId: bookTemplateId
                )
                
                // Tüm kopyaları sırayla ekle
                let copyPublishers = copies.map { copy in
                    self.firebaseService.addBookCopy(copy)
                }
                
                // Tüm copy ekleme işlemlerini birleştir
                return Publishers.MergeMany(copyPublishers)
                    .collect()
                    .eraseToAnyPublisher()
            }
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] result in
                    self?.isAddingBook = false
                    
                    if case .failure(let error) = result {
                        self?.showAlert(
                            title: "Ekleme Hatası",
                            message: "Kitap eklenirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] copyIds in
                    guard let self = self else { return }
                    
                    // Başarılı ekleme
                    self.clearAddBookForm()
                    self.showAddBookSheet = false
                    self.nextBookId += 1
                    self.loadBooks()
                    
                    self.showAlert(
                        title: "Başarılı",
                        message: "Kitap ve \(copyIds.count) kopya başarıyla eklendi"
                    )
                    
                    print("✅ Yeni kitap ve \(copyIds.count) kopya eklendi")
                    
                    // Completion çağır
                    completion()
                }
            )
            .store(in: &cancellables)
    }
    
    /// Yeni kitap ekle
    func addNewBook() {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Kitap eklemek için internet bağlantısı gereklidir")
            return
        }
        
        guard authService.hasPermission(.manageBooks) else {
            showAlert(title: "Yetki Hatası", message: "Kitap ekleme yetkiniz yok")
            return
        }
        
        guard isAddBookFormValid else {
            showAlert(title: "Form Hatası", message: "Lütfen tüm zorunlu alanları doldurun")
            return
        }
        
        isAddingBook = true
        
        let newBook = BookTemplate(
            title: newBookTitle.trimmed,
            author: newBookAuthor.trimmed,
            isbn: newBookISBN.trimmed,
            publisher: newBookPublisher.trimmed,
            editor: newBookEditor.trimmed,
            category: newBookCategory.trimmed,
            description: newBookDescription.trimmed
        )
        
        firebaseService.addBookTemplate(newBook)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isAddingBook = false
                    
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Ekleme Hatası",
                            message: "Kitap eklenirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] bookId in
                    // Başarılı ekleme
                    self?.clearAddBookForm()
                    self?.showAddBookSheet = false
                    self?.nextBookId += 1 // ID'yi artır
                    self?.loadBooks() // Listeyi yenile
                    
                    self?.showAlert(
                        title: "Başarılı",
                        message: "Kitap başarıyla eklendi"
                    )
                    
                    print("✅ Yeni kitap eklendi: \(bookId)")
                }
            )
            .store(in: &cancellables)
    }
    /// Kitap template'ini ve tüm kopyalarını sil
    func deleteBookWithAllCopies(_ book: BookTemplate) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Silme işlemi için internet bağlantısı gereklidir")
            return
        }
        
        guard authService.hasPermission(.manageBooks) else {
            showAlert(title: "Yetki Hatası", message: "Kitap silme yetkiniz yok")
            return
        }
        
        guard let bookId = book.id else {
            showAlert(title: "Hata", message: "Kitap ID'si bulunamadı")
            return
        }
        
        alertTitle = "Kitabı Sil"
        alertMessage = """
                '\(book.title)' kitabını silmek istediğinizden emin misiniz?
                
                Bu işlem kitap şablonunu ve tüm fiziksel kopyalarını kalıcı olarak silecektir.
                """
        showAlert = true
        
        
        // Silme işlemini bekletmede tut
        pendingDeleteBookId = bookId
        pendingDeleteBookTitle = book.title
    }
    
    /// Silme işlemini onayla ve gerçekleştir
    func confirmDeleteBookWithAllCopies() {
        guard let bookId = pendingDeleteBookId,
              let bookTitle = pendingDeleteBookTitle else {
            return
        }
        
        isLoading = true
        
        // 1. Önce tüm kopyaları al
        firebaseService.fetchBookCopies(for: bookId)
            .flatMap { [weak self] copies -> AnyPublisher<Void, Error> in
                guard let self = self else {
                    return Fail(error: FirebaseError.invalidData).eraseToAnyPublisher()
                }
                
                // 2. Tüm kopyaları sil
                if copies.isEmpty {
                    return Just(()).setFailureType(to: Error.self).eraseToAnyPublisher()
                }
                
                let deleteCopyPublishers = copies.compactMap { copy -> AnyPublisher<Void, Error>? in
                    guard let copyId = copy.id else { return nil }
                    return self.firebaseService.deleteBookCopy(id: copyId)
                }
                
                return Publishers.MergeMany(deleteCopyPublishers)
                    .collect()
                    .map { _ in () }
                    .eraseToAnyPublisher()
            }
            .flatMap { [weak self] _ -> AnyPublisher<Void, Error> in
                guard let self = self else {
                    return Fail(error: FirebaseError.invalidData).eraseToAnyPublisher()
                }
                
                // 3. Son olarak kitap template'ini sil
                return self.firebaseService.deleteBookTemplate(id: bookId)
            }
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    self?.pendingDeleteBookId = nil
                    self?.pendingDeleteBookTitle = nil
                    
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Silme Hatası",
                            message: "Kitap silinirken bir hata oluştu. Lütfen tekrar deneyin."
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    self?.loadBooks()
                    
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.success)
                    
                    self?.showAlert(
                        title: "Başarılı",
                        message: "'\(bookTitle)' kitabı ve tüm kopyaları başarıyla silindi."
                    )
                    
                    print("✅ Kitap ve tüm kopyaları silindi: \(bookId)")
                }
            )
            .store(in: &cancellables)
    }
    
    /// Silme işlemini iptal et
    func cancelDeleteBook() {
        pendingDeleteBookId = nil
        pendingDeleteBookTitle = nil
    }
}


// MARK: - Form Management
extension BookListViewModel {
    
    /// Yeni kitap formunu aç
    func openAddBookForm() {
        clearAddBookForm()
        showAddBookSheet = true
    }
    
    /// Yeni kitap formunu temizle
    func clearAddBookForm() {
        // Bu metot tüm alanları temizler.
        newBookTitle = ""
        newBookAuthor = ""
        newBookISBN = ""
        newBookPublisher = ""
        newBookEditor = ""
        newBookCategory = ""
        newBookDescription = ""
    }
    
    /// ISBN haricindeki alanları temizler. Barkod okutma/ISBN değişimi sonrası API çağrısı için idealdir.
    func clearFormExceptISBN() {
        newBookTitle = ""
        newBookAuthor = ""
        newBookPublisher = ""
        newBookEditor = ""
        newBookCategory = ""
        newBookDescription = ""
    }
    
    
    
    /// Form validasyon hatalarını al
    var addBookFormErrors: [String] {
        var errors: [String] = []
        
        if newBookTitle.trimmed.isEmpty {
            errors.append("Kitap adı boş olamaz")
        }
        
        if newBookAuthor.trimmed.isEmpty {
            errors.append("Yazar adı boş olamaz")
        }
        
        if newBookISBN.trimmed.isEmpty {
            errors.append("ISBN numarası boş olamaz")
        } else if !BarcodeGenerator.isValidBarcode(newBookISBN) {
            errors.append("Geçersiz ISBN formatı")
        }
        
        if newBookPublisher.trimmed.isEmpty {
            errors.append("Yayınevi boş olamaz")
        }
        
        return errors
    }
}


// MARK: - Barcode Search
extension BookListViewModel {
    
    /// Barkod ile kitap ara
    func searchByBarcode(_ barcode: String) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Barkod arama için internet bağlantısı gereklidir")
            return
        }
        
        isLoading = true
        
        firebaseService.findBookCopy(by: barcode)
            .flatMap { [weak self] bookCopy -> AnyPublisher<BookTemplate?, Error> in
                guard let self = self, let bookCopy = bookCopy else {
                    return Just(nil).setFailureType(to: Error.self).eraseToAnyPublisher()
                }
                
                // BookCopy bulundu, şimdi BookTemplate'i bul
                return self.firebaseService.fetchBookTemplates()
                    .map { templates in
                        templates.first { $0.id == bookCopy.bookTemplateId }
                    }
                    .eraseToAnyPublisher()
            }
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Arama Hatası",
                            message: "Barkod arama sırasında hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] bookTemplate in
                    if let book = bookTemplate {
                        // Kitap bulundu, search text'e kitap adını yaz
                        self?.searchText = book.title
                        self?.filterBooks()
                        
                        self?.showAlert(
                            title: "Kitap Bulundu",
                            message: "'\(book.title)' kitabı listelendi"
                        )
                    } else {
                        self?.showAlert(
                            title: "Kitap Bulunamadı",
                            message: "Bu barkoda sahip kitap bulunamadı"
                        )
                    }
                }
            )
            .store(in: &cancellables)
    }
}


// MARK: - Helper Methods
extension BookListViewModel {
    
    /// Alert göster
    private func showAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
    
    /// Loading durumunu kontrol et
    var showLoadingIndicator: Bool {
        return isLoading || loadingState.isLoading
    }
    
    /// Empty state göster mi?
    var showEmptyState: Bool {
        return !isLoading && filteredBooks.isEmpty && loadingState != .loading
    }
    
    /// Empty state mesajı
    var emptyStateMessage: String {
        if !searchText.isEmpty || selectedCategory != "Tümü" {
            return "Arama kriterlerinize uygun kitap bulunamadı"
        } else if bookTemplates.isEmpty {
            return "Henüz kitap eklenmemiş"
        } else {
            return "Kitap bulunamadı"
        }
    }
}

// MARK: - Demo/Development Methods
#if DEBUG
extension BookListViewModel {
    
    /// Demo verisi yükle
    func loadDemoData() {
        // Demo kitapları oluştur
        let demoBooks = [
            BookTemplate(title: "Swift Programlama", author: "Test Yazar", isbn: "123456789", publisher: "Test Yayınevi"),
            BookTemplate(title: "iOS Geliştirme", author: "Demo Author", isbn: "987654321", publisher: "Demo Publisher")
        ]
        
        self.bookTemplates = demoBooks
        self.filterBooks()
        self.loadingState = .success
    }
}
#endif


