//
//  BorrowingViewModel.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 15.10.2025.
//

import Foundation
import Combine
import SwiftUI

// MARK: - BorrowingViewModel
// Kitap ödünç verme ve iade işlemlerini yöneten ViewModel
@MainActor
class BorrowingViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var borrowedBooks: [BorrowedBook] = []
    @Published var filteredBorrowedBooks: [BorrowedBook] = []
    @Published var overdueBooks: [BorrowedBook] = []
    @Published var searchText = ""
    @Published var filterOption: BorrowFilterOption = .all
    @Published var isLoading = false
    @Published var loadingState: LoadingState = .idle
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    
    // Borrow book properties
    @Published var showBorrowBookSheet = false
    @Published var borrowStudentNumber = ""
    @Published var borrowBookBarcode = ""
    @Published var selectedStudent: Student?
    @Published var selectedBookCopy: BookCopy?
    @Published var selectedBookTemplate: BookTemplate?
    @Published var isBorrowingBook = false
    
    // Return book properties
    @Published var isReturningBook = false
    
    // MARK: - Private Properties
    private let firebaseService = FirebaseService.shared
    private let networkManager = NetworkManager.shared
    private let authService = AuthenticationService.shared
    private var cancellables = Set<AnyCancellable>()
    private var students: [Student] = []
    private var bookCopies: [BookCopy] = []
    private var bookTemplates: [BookTemplate] = []
    
    private var studentCache: [String: Student] = [:]
    private var bookCopyCache: [String: BookCopy] = [:]
    private var bookTemplateCache: [String: BookTemplate] = [:]
    
    // MARK: - Computed Properties
    var canManageBorrowing: Bool {
        return authService.hasPermission(.manageBorrowing) && networkManager.isOnline
    }
    
    var overdueCount: Int {
        return overdueBooks.count
    }
    
    var totalBorrowedCount: Int {
        return borrowedBooks.filter { !$0.isReturned }.count
    }
    
    var isBorrowFormValid: Bool {
        guard !borrowStudentNumber.trimmed.isEmpty,
              !borrowBookBarcode.trimmed.isEmpty,
              let student = selectedStudent,
              let _ = selectedBookCopy else {
            return false
        }
        
        // ÖNEMLİ: Limit kontrolü ekleyin
        let activeBorrows = borrowedBooks.filter {
            $0.studentId == student.id && !$0.isReturned
        }
        
        // Eğer limit doluysa form geçersiz
        if activeBorrows.count >= BorrowingRule.maxBooksPerStudent {
            return false  // ← BU EKLENMELİ
        }
        
        return true
    }
    
    // MARK: - Init
    init() {
        setupBindings()
        loadData()
    }
    
    // MARK: - Setup Bindings
    private func setupBindings() {
        // Search text değişikliklerini dinle
        $searchText
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] _ in
                self?.filterBorrowedBooks()
            }
            .store(in: &cancellables)
        
        // Filter option değişikliklerini dinle
        $filterOption
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.filterBorrowedBooks()
            }
            .store(in: &cancellables)
        
        // Network durumu değişikliklerini dinle
        networkManager.$isOnline
            .sink { [weak self] isOnline in
                // Sadece ilk açılışta ve veri boşsa yükle
                if isOnline &&
                    self?.borrowedBooks.isEmpty == true &&
                    self?.loadingState != .loading {
                    self?.loadData()
                }
            }
            .store(in: &cancellables)
    }
}

// MARK: - Data Loading
extension BorrowingViewModel {
    
    /// Tüm verileri yükle
    func loadData() {
        guard networkManager.isOnline else {
            loadingState = .error("İnternet bağlantısı gereklidir")
            return
        }
        
        isLoading = true
        loadingState = .loading
        
        let group = DispatchGroup()
        var loadErrors: [String: Error] = [:]
        
        // 1. Borrowed Books
        group.enter()
        firebaseService.fetchBorrowedBooks()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        loadErrors["borrowedBooks"] = error
                        print("❌ Borrowed Books yüklenemedi: \(error.localizedDescription)")
                    }
                    group.leave()
                },
                receiveValue: { [weak self] borrowedBooks in
                    self?.borrowedBooks = borrowedBooks
                    print("✅ \(borrowedBooks.count) ödünç kaydı yüklendi")
                }
            )
            .store(in: &cancellables)
        
        // 2. Students
        group.enter()
        firebaseService.fetchStudents()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        loadErrors["students"] = error
                        print("❌ Students yüklenemedi: \(error.localizedDescription)")
                    }
                    group.leave()
                },
                receiveValue: { [weak self] students in
                    self?.students = students
                    print("✅ \(students.count) öğrenci yüklendi")
                }
            )
            .store(in: &cancellables)
        
        // 3. Book Copies
        group.enter()
        firebaseService.fetchAllBookCopies()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        loadErrors["bookCopies"] = error
                        print("❌ Book Copies yüklenemedi: \(error.localizedDescription)")
                    }
                    group.leave()
                },
                receiveValue: { [weak self] bookCopies in
                    self?.bookCopies = bookCopies
                    print("✅ \(bookCopies.count) kitap kopyası yüklendi")
                }
            )
            .store(in: &cancellables)
        
        // 4. Book Templates
        group.enter()
        firebaseService.fetchBookTemplates()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        loadErrors["bookTemplates"] = error
                        print("❌ Book Templates yüklenemedi: \(error.localizedDescription)")
                    }
                    group.leave()
                },
                receiveValue: { [weak self] bookTemplates in
                    self?.bookTemplates = bookTemplates
                    print("✅ \(bookTemplates.count) kitap şablonu yüklendi")
                }
            )
            .store(in: &cancellables)
        
       
        
        // Tüm işlemler tamamlandığında
        group.notify(queue: .main) { [weak self] in
            guard let self = self else { return }
            
            self.isLoading = false
            
            self.checkOverdueBooks()

            self.buildCaches() // performans artışı
            
            // Hata analizi
            let totalDataSources = 4
            let failedCount = loadErrors.count
            let successCount = totalDataSources - failedCount
            
            if failedCount == totalDataSources {
                // TÜM veriler yüklenemedi - TAM BAŞARISIZ
                self.loadingState = .error("Veriler yüklenemedi")
                self.showAlert(
                    title: "Yükleme Hatası",
                    message: "Hiçbir veri yüklenemedi. Lütfen internet bağlantınızı kontrol edin ve tekrar deneyin."
                )
                
            } else if failedCount > 0 {
                // BAZI veriler yüklenemedi - KISMI BAŞARILI
                self.loadingState = .success
                self.filterBorrowedBooks()
                
                print("⚠️ Kısmi yükleme: \(successCount)/\(totalDataSources) başarılı")
                
                // Kullanıcıya hangi verilerin yüklenemediğini söyle
                let failedDataNames = loadErrors.keys.joined(separator: ", ")
                self.showAlert(
                    title: "Kısmi Yükleme",
                    message: "Bazı veriler yüklenemedi: \(failedDataNames). Uygulama sınırlı özelliklerle çalışabilir."
                )
                
            } else {
                // TÜM veriler başarılı - TAM BAŞARILI
                self.loadingState = .success
                self.filterBorrowedBooks()
                
                print("✅ Tüm veriler başarıyla yüklendi:")
                print("   📚 \(self.borrowedBooks.count) ödünç kaydı")
                print("   👥 \(self.students.count) öğrenci")
                print("   📖 \(self.bookCopies.count) kitap kopyası")
                print("   📕 \(self.bookTemplates.count) kitap şablonu")
                print("   ⏰ \(self.overdueBooks.count) gecikmiş kitap (filtrelendi)")
            }
        }
    }
    
    /// Cache'leri oluştur (Performance için)
    private func buildCaches() {
        studentCache = Dictionary(uniqueKeysWithValues: students.compactMap {
            guard let id = $0.id else { return nil }
            return (id, $0)
        })
        
        bookCopyCache = Dictionary(uniqueKeysWithValues: bookCopies.compactMap {
            guard let id = $0.id else { return nil }
            return (id, $0)
        })
        
        bookTemplateCache = Dictionary(uniqueKeysWithValues: bookTemplates.compactMap {
            guard let id = $0.id else { return nil }
            return (id, $0)
        })
        
        print("🗄️ Cache'ler oluşturuldu")
    }
    
    
    /// Verileri yenile
    func refreshData() {
        loadData()
    }
}

// MARK: - Filtering & Search
extension BorrowingViewModel {
    
    /// Ödünç kitapları filtrele
    private func filterBorrowedBooks() {
        var filtered = borrowedBooks
        
        // Durum filtresi
        switch filterOption {
        case .all:
            break // Tümünü göster
        case .active:
            filtered = filtered.filter { !$0.isReturned }
        case .returned:
            filtered = filtered.filter { $0.isReturned }
        case .overdue:
            filtered = filtered.filter { $0.isOverdue }
        }
        
        // Arama filtresi
        if !searchText.trimmed.isEmpty {
            let searchTerm = searchText.searchNormalized
            filtered = filtered.filter { borrowRecord in
                // Öğrenci bilgilerinde ara
                let student = students.first { $0.id == borrowRecord.studentId }
                let studentMatch = student?.name.searchNormalized.contains(searchTerm) == true ||
                student?.surname.searchNormalized.contains(searchTerm) == true ||
                student?.studentNumber.contains(searchTerm) == true
                
                // Kitap bilgilerinde ara
                let bookCopy = bookCopies.first { $0.id == borrowRecord.bookCopyId }
                let bookTemplate = bookTemplates.first { $0.id == bookCopy?.bookTemplateId }
                let bookMatch = bookTemplate?.title.searchNormalized.contains(searchTerm) == true ||
                bookTemplate?.author.searchNormalized.contains(searchTerm) == true ||
                bookCopy?.barcode.contains(searchTerm) == true
                
                return studentMatch || bookMatch
            }
        }
        
        // Tarihe göre sırala (en yeni önce)
        filteredBorrowedBooks = filtered.sorted { $0.borrowDate.dateValue() > $1.borrowDate.dateValue() }
    }
    
    /// Arama metnini temizle
    func clearSearch() {
        searchText = ""
    }
    
    /// Filtreyi sıfırla
    func clearFilter() {
        filterOption = .all
    }
}

// MARK: - Borrow Book
extension BorrowingViewModel {
    
    /// Ödünç verme formunu aç
    func openBorrowBookForm() {
        clearBorrowForm()
        showBorrowBookSheet = true
    }
    
    /// Öğrenci numarası ile öğrenci ara
    func searchStudent() {
        guard !borrowStudentNumber.trimmed.isEmpty else {
            selectedStudent = nil
            return
        }
        
        let studentNumber = borrowStudentNumber.trimmed
        
        if let student = students.first(where: { $0.studentNumber == studentNumber }) {
            selectedStudent = student
            
            // Öğrencinin mevcut ödünç kitap sayısını kontrol et
            checkStudentBorrowLimit(student: student)
        } else {
            selectedStudent = nil
            showAlert(
                title: "Öğrenci Bulunamadı",
                message: "Bu numaraya sahip öğrenci bulunamadı: \(studentNumber)"
            )
        }
    }
    
    /// Barkod ile kitap ara
    func searchBookByBarcode() {
        guard !borrowBookBarcode.trimmed.isEmpty else {
            selectedBookCopy = nil
            selectedBookTemplate = nil
            return
        }
        
        let barcode = borrowBookBarcode.trimmed
        
        if let bookCopy = bookCopies.first(where: { $0.barcode == barcode }) {
            selectedBookCopy = bookCopy
            
            // BookTemplate'i bul
            if let bookTemplate = bookTemplates.first(where: { $0.id == bookCopy.bookTemplateId }) {
                selectedBookTemplate = bookTemplate
                
                // Kitap müsaitlik kontrolü
                checkBookAvailability(bookCopy: bookCopy)
            }
        } else {
            selectedBookCopy = nil
            selectedBookTemplate = nil
            showAlert(
                title: "Kitap Bulunamadı",
                message: "Bu barkoda sahip kitap bulunamadı: \(barcode)"
            )
        }
    }
    
    /// Öğrencinin ödünç limitini kontrol et
    private func checkStudentBorrowLimit(student: Student) {
        let activeBorrows = borrowedBooks.filter {
            $0.studentId == student.id && !$0.isReturned
        }
        
        if activeBorrows.count >= BorrowingRule.maxBooksPerStudent {
            showAlert(
                title: "Limit Aşıldı",
                message: "\(student.fullName) öğrencisi maksimum kitap limitine ulaştı (\(activeBorrows.count)/\(BorrowingRule.maxBooksPerStudent))"
            )
        }
    }
    
    /// Kitap müsaitlik kontrolü
    private func checkBookAvailability(bookCopy: BookCopy) {
        if !bookCopy.isAvailable {
            showAlert(
                title: "Kitap Müsait Değil",
                message: "Bu kitap şu anda ödünçte. Barkod: \(bookCopy.barcode)"
            )
        }
    }
    
    /// Kitap şablonundan müsait kopya seç
    func selectBookFromTemplate(_ bookTemplate: BookTemplate) {
        guard let templateId = bookTemplate.id else {
            showAlert(
                title: "Hata",
                message: "Geçersiz kitap bilgisi"
            )
            return
        }
        
        // Bu kitap şablonuna ait müsait kopyaları bul
        let availableCopies = bookCopies.filter {
            $0.bookTemplateId == templateId && $0.isAvailable
        }
        
        guard let firstAvailableCopy = availableCopies.first else {
            showAlert(
                title: "Müsait Kopya Yok",
                message: "'\(bookTemplate.title)' kitabının tüm kopyaları ödünçte. Lütfen başka bir kitap seçin."
            )
            return
        }
        
        // Seçilen kitap bilgilerini kaydet
        selectedBookTemplate = bookTemplate
        selectedBookCopy = firstAvailableCopy
        borrowBookBarcode = firstAvailableCopy.barcode
        
        // Kitap müsaitlik kontrolü
        checkBookAvailability(bookCopy: firstAvailableCopy)
        
        print("✅ Kitap seçildi: \(bookTemplate.title) - Barkod: \(firstAvailableCopy.barcode)")
    }
    
    /// Ödünç verme işlemini gerçekleştir
    func borrowBook() {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Ödünç verme için internet bağlantısı gereklidir")
            return
        }
        
        guard canManageBorrowing else {
            showAlert(title: "Yetki Hatası", message: "Ödünç verme yetkiniz yok")
            return
        }
        
        guard let student = selectedStudent,
              let bookCopy = selectedBookCopy,
              let bookTemplate = selectedBookTemplate else {
            showAlert(title: "Eksik Bilgi", message: "Lütfen öğrenci ve kitap bilgilerini kontrol edin")
            return
        }
        
        // Final validasyonlar
        let validationResult = validateBorrowOperation(student: student, bookCopy: bookCopy, bookTemplate: bookTemplate)
        if !validationResult.isValid {
            showAlert(title: "Ödünç Verilemez", message: validationResult.message)
            return
        }
        
        isBorrowingBook = true
        
        guard let bookCopyId = bookCopy.id,
              let studentId = student.id else {
            showAlert(title: "Hata", message: "Geçersiz veri")
            return
        }
        
        // Ödünç kaydı oluştur
        let borrowRecord = BorrowedBook(
            bookCopyId: bookCopyId,
            studentId: studentId,
            borrowDays: BorrowingRule.defaultBorrowDays
        )
        
        // Önce ödünç kaydını oluştur
        firebaseService.createBorrowRecord(borrowRecord)
            .flatMap { [weak self] _ -> AnyPublisher<Void, Error> in
                guard let self = self else {
                    return Empty().eraseToAnyPublisher()
                }
                // Sonra kitap kopyasının durumunu güncelle
                var updatedBookCopy = bookCopy
                updatedBookCopy.isAvailable = false
                return self.firebaseService.updateBookCopy(updatedBookCopy)
            }
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isBorrowingBook = false
                    
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Ödünç Verme Hatası",
                            message: "Kitap ödünç verilirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    // Başarılı ödünç verme
                    self?.clearBorrowForm()
                    self?.showBorrowBookSheet = false
                    self?.loadData() // Verileri yenile
                    
                    self?.showAlert(
                        title: "Başarılı",
                        message: "'\(bookTemplate.title)' kitabı \(student.fullName) öğrencisine ödünç verildi"
                    )
                    
                    print("✅ Kitap ödünç verildi: \(bookTemplate.title) -> \(student.fullName)")
                }
            )
            .store(in: &cancellables)
    }
    
    /// Ödünç verme validasyonu
    private func validateBorrowOperation(student: Student, bookCopy: BookCopy, bookTemplate: BookTemplate) -> (isValid: Bool, message: String) {
        
        // Öğrenci aktif mi?
        if student.id == nil {
            return (false, "Geçersiz öğrenci bilgisi")
        }
        
        // Kitap müsait mi?
        if !bookCopy.isAvailable {
            return (false, "Bu kitap şu anda müsait değil")
        }
        
        // Öğrencinin mevcut ödünç sayısı
        let studentActiveBorrows = borrowedBooks.filter {
            $0.studentId == student.id && !$0.isReturned
        }
        
        if !BorrowingRule.canBorrowBook(currentBorrowCount: studentActiveBorrows.count) {
            return (false, "Öğrenci maksimum kitap limitine ulaştı (\(studentActiveBorrows.count)/\(BorrowingRule.maxBooksPerStudent))")
        }
        
        guard let templateId = bookTemplate.id else {
            return (false, "Kitap kimliği bulunamadı")
        }
        
        // Aynı kitaptan alma kontrolü
        if !BorrowingRule.canBorrowSameBook(
            studentBorrowedBooks: studentActiveBorrows,
            targetBookTemplateId: templateId,
            allBookCopies: bookCopies
        ) {
            return (false, "Öğrenci zaten bu kitaptan ödünç almış")
        }
        
        return (true, "")
    }
}

// MARK: - Return Book
extension BorrowingViewModel {
    
    /// Kitap iade et
    func returnBook(_ borrowRecord: BorrowedBook) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "İade işlemi için internet bağlantısı gereklidir")
            return
        }
        
        guard canManageBorrowing else {
            showAlert(title: "Yetki Hatası", message: "İade işlemi yetkiniz yok")
            return
        }
        
        guard !borrowRecord.isReturned else {
            showAlert(title: "Zaten İade Edilmiş", message: "Bu kitap zaten iade edilmiş")
            return
        }
        
        isReturningBook = true
        
        guard let borrowedBookId = borrowRecord.id else {
            showAlert(title: "Hata", message: "Geçersiz ödünç kaydı")
            return
        }
        
        // Önce ödünç kaydını güncelle
        firebaseService.returnBook(borrowedBookId: borrowedBookId)
            .flatMap { [weak self] _ -> AnyPublisher<Void, Error> in
                guard let self = self else {
                    return Empty().eraseToAnyPublisher()
                }
                // Sonra kitap kopyasının durumunu güncelle
                guard let bookCopy = self.bookCopies.first(where: { $0.id == borrowRecord.bookCopyId }) else {
                    return Fail(error: FirebaseError.dataNotFound).eraseToAnyPublisher()
                }
                
                var updatedBookCopy = bookCopy
                updatedBookCopy.isAvailable = true
                return self.firebaseService.updateBookCopy(updatedBookCopy)
            }
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isReturningBook = false
                    
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "İade Hatası",
                            message: "Kitap iade edilirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    // Başarılı iade
                    self?.loadData() // Verileri yenile
                    
                    // Öğrenci ve kitap bilgilerini bul
                    let student = self?.students.first { $0.id == borrowRecord.studentId }
                    let bookCopy = self?.bookCopies.first { $0.id == borrowRecord.bookCopyId }
                    let bookTemplate = self?.bookTemplates.first { $0.id == bookCopy?.bookTemplateId }
                    
                    self?.showAlert(
                        title: "İade Başarılı",
                        message: "'\(bookTemplate?.title ?? "Kitap")' \(student?.fullName ?? "öğrenci")'den iade alındı"
                    )
                    
                    print("✅ Kitap iade edildi: \(bookTemplate?.title ?? "Unknown") <- \(student?.fullName ?? "Unknown")")
                }
            )
            .store(in: &cancellables)
    }
}

// MARK: - Helper Methods
extension BorrowingViewModel {
    
    /// Ödünç verme formunu temizle
    func clearBorrowForm() {
        borrowStudentNumber = ""
        borrowBookBarcode = ""
        selectedStudent = nil
        selectedBookCopy = nil
        selectedBookTemplate = nil
    }
    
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
        return !isLoading && filteredBorrowedBooks.isEmpty && loadingState != .loading
    }
    
    /// Empty state mesajı
    var emptyStateMessage: String {
        switch filterOption {
        case .all:
            return searchText.isEmpty ? "Henüz ödünç verilen kitap yok" : "Arama kriterlerinize uygun kayıt bulunamadı"
        case .active:
            return "Şu anda ödünçte olan kitap yok"
        case .returned:
            return "İade edilmiş kitap bulunamadı"
        case .overdue:
            return "Süresi geçmiş kitap yok"
        }
    }
    
    /// Öğrenci bilgisini al
    func getStudentInfo(for borrowRecord: BorrowedBook) -> Student? {
        return students.first { $0.id == borrowRecord.studentId }
    }
    
    /// Kitap bilgisini al
    func getBookInfo(for borrowRecord: BorrowedBook) -> (copy: BookCopy?, template: BookTemplate?) {
        let bookCopy = bookCopies.first { $0.id == borrowRecord.bookCopyId }
        let bookTemplate = bookTemplates.first { $0.id == bookCopy?.bookTemplateId }
        return (copy: bookCopy, template: bookTemplate)
    }
    
    /// İstatistik bilgileri
    var statisticsInfo: BorrowingStatistics {
        let total = borrowedBooks.count
        let active = borrowedBooks.filter { !$0.isReturned }.count
        let returned = borrowedBooks.filter { $0.isReturned }.count
        let overdue = overdueBooks.count
        
        return BorrowingStatistics(
            total: total,
            active: active,
            returned: returned,
            overdue: overdue
        )
    }
}

// MARK: - Overdue Management
extension BorrowingViewModel {
    
    /// Gecikmiş kitapları kontrol et
    func checkOverdueBooks() {
        let currentOverdue = borrowedBooks.filter { $0.isOverdue }
        overdueBooks = currentOverdue
        
        if !currentOverdue.isEmpty {
            print("⚠️ \(currentOverdue.count) kitap süresi geçmiş")
        }
    }
    
    /// Gecikmiş kitap uyarısı var mı?
    var hasOverdueWarning: Bool {
        return !overdueBooks.isEmpty
    }
    
    /// Gecikmiş kitap uyarı mesajı
    var overdueWarningMessage: String {
        let count = overdueBooks.count
        if count == 1 {
            return "1 kitabın süresi geçmiş"
        } else {
            return "\(count) kitabın süresi geçmiş"
        }
    }
    
    /// Yakında süresi dolacak kitapları al
    func getUpcomingDueBooks(days: Int = 2) -> [BorrowedBook] {
        let warningDate = Date().addingDays(days)
        
        return borrowedBooks.filter { borrowRecord in
            !borrowRecord.isReturned &&
            !borrowRecord.isOverdue &&
            borrowRecord.dueDate.dateValue() <= warningDate
        }
    }
}

// MARK: - Reports & Analytics
extension BorrowingViewModel {
    
    /// Aylık ödünç raporu
    func getMonthlyBorrowReport() -> MonthlyBorrowReport {
        let calendar = Calendar.current
        let now = Date()
        let thisMonth = calendar.component(.month, from: now)
        let thisYear = calendar.component(.year, from: now)
        
        let thisMonthBorrows = borrowedBooks.filter { borrowRecord in
            let borrowDate = borrowRecord.borrowDate.dateValue()
            let borrowMonth = calendar.component(.month, from: borrowDate)
            let borrowYear = calendar.component(.year, from: borrowDate)
            return borrowMonth == thisMonth && borrowYear == thisYear
        }
        
        let thisMonthReturns = borrowedBooks.filter { borrowRecord in
            guard let returnDate = borrowRecord.returnDate?.dateValue() else { return false }
            let returnMonth = calendar.component(.month, from: returnDate)
            let returnYear = calendar.component(.year, from: returnDate)
            return returnMonth == thisMonth && returnYear == thisYear
        }
        
        return MonthlyBorrowReport(
            month: thisMonth,
            year: thisYear,
            totalBorrows: thisMonthBorrows.count,
            totalReturns: thisMonthReturns.count,
            activeBorrows: thisMonthBorrows.filter { !$0.isReturned }.count
        )
    }
    
    /// En çok ödünç alınan kitaplar
    func getMostBorrowedBooks(limit: Int = 5) -> [(template: BookTemplate, count: Int)] {
        var bookBorrowCounts: [String: Int] = [:]
        
        // Her kitap şablonu için ödünç sayısını hesapla
        for borrowRecord in borrowedBooks {
            if let bookCopy = bookCopies.first(where: { $0.id == borrowRecord.bookCopyId }) {
                let templateId = bookCopy.bookTemplateId
                bookBorrowCounts[templateId, default: 0] += 1
            }
        }
        
        // En çok ödünç alınanları sırala
        let sortedBooks = bookBorrowCounts
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .compactMap { (templateId, count) -> (template: BookTemplate, count: Int)? in
                guard let template = bookTemplates.first(where: { $0.id == templateId }) else { return nil }
                return (template: template, count: count)
            }
        
        return Array(sortedBooks)
    }
    
    /// En aktif öğrenciler
    func getMostActiveStudents(limit: Int = 5) -> [(student: Student, count: Int)] {
        var studentBorrowCounts: [String: Int] = [:]
        
        // Her öğrenci için ödünç sayısını hesapla
        for borrowRecord in borrowedBooks {
            let studentId = borrowRecord.studentId
            studentBorrowCounts[studentId, default: 0] += 1
        }
        
        // En aktif öğrencileri sırala
        let sortedStudents = studentBorrowCounts
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .compactMap { (studentId, count) -> (student: Student, count: Int)? in
                guard let student = students.first(where: { $0.id == studentId }) else { return nil }
                return (student: student, count: count)
            }
        
        return Array(sortedStudents)
    }
}

// MARK: - Demo/Development Methods
#if DEBUG
extension BorrowingViewModel {
    
    /// Demo verisi yükle
    func loadDemoData() {
        // Demo öğrenciler
        let demoStudents = [
            Student(name: "Ahmet", surname: "Yılmaz", studentNumber: "2021001", phoneNumber: "+90 555 123 4567"),
            Student(name: "Ayşe", surname: "Demir", studentNumber: "2021002", phoneNumber: "+90 555 987 6543")
        ]
        
        // Demo kitaplar
        let demoBooks = [
            BookTemplate(title: "Swift Programlama", author: "Test Yazar", isbn: "123456789", publisher: "Test Yayınevi"),
            BookTemplate(title: "iOS Geliştirme", author: "Demo Author", isbn: "987654321", publisher: "Demo Publisher")
        ]
        
        // Demo kopyalar
        let demoCopies = [
            BookCopy(bookId: 1, barcode: "123456789", copyNumber: 1, bookTemplateId: "book1"),
            BookCopy(bookId: 2, barcode: "987654321", copyNumber: 1, bookTemplateId: "book2")
        ]
        
        // Demo ödünç kayıtları
        let demoBorrows = [
            BorrowedBook(bookCopyId: "copy1", studentId: "student1"),
            BorrowedBook(bookCopyId: "copy2", studentId: "student2")
        ]
        
        self.students = demoStudents
        self.bookTemplates = demoBooks
        self.bookCopies = demoCopies
        self.borrowedBooks = demoBorrows
        self.filterBorrowedBooks()
        self.loadingState = .success
    }
    
    /// Demo form verisi doldur
    func fillDemoBorrowForm() {
        borrowStudentNumber = "2021001"
        borrowBookBarcode = "123456789"
    }
}
#endif

// MARK: - Supporting Types
enum BorrowFilterOption: String, CaseIterable {
    case all = "Tümü"
    case active = "Ödünçte"
    case returned = "İade Edildi"
    case overdue = "Süresi Geçti"
    
    var displayName: String {
        return rawValue
    }
    
    var icon: String {
        switch self {
        case .all:
            return "list.bullet"
        case .active:
            return "book.fill"
        case .returned:
            return "checkmark.circle.fill"
        case .overdue:
            return "exclamationmark.triangle.fill"
        }
    }
}

struct BorrowingStatistics {
    let total: Int
    let active: Int
    let returned: Int
    let overdue: Int
    
    var returnRate: Double {
        guard total > 0 else { return 0 }
        return Double(returned) / Double(total) * 100
    }
    
    var overdueRate: Double {
        guard active > 0 else { return 0 }
        return Double(overdue) / Double(active) * 100
    }
}

struct MonthlyBorrowReport {
    let month: Int
    let year: Int
    let totalBorrows: Int
    let totalReturns: Int
    let activeBorrows: Int
    
    var monthName: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.monthSymbols[month - 1]
    }
    
    var displayText: String {
        return "\(monthName) \(year): \(totalBorrows) ödünç, \(totalReturns) iade"
    }
}
