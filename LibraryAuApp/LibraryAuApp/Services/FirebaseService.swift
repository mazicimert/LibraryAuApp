//
//  FirebaseService.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 11.09.2025.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine


// MARK: - FirebaseService
// Tüm Firebase Firestore işlemlerini yönetir
class FirebaseService: ObservableObject {
    
    // MARK: - Singleton
    static let shared = FirebaseService()
    
    // MARK: - Firestore Reference
    private let db = Firestore.firestore()
    
    // MARK: - Collection Names
    private struct Collections {
        static let bookTemplates = "bookTemplates"
        static let bookCopies = "bookCopies"
        static let students = "students"
        static let adminUsers = "adminUsers"
        static let borrowedBooks = "borrowedBooks"
        static let appSettings = "appSettings"
    }
    
    // MARK: - Publishers (Combine için)
    @Published var networkStatus: NetworkStatus = .connected
    @Published var syncStatus: LoadingState = .idle
    
    private var cancellables = Set<AnyCancellable>()
    
    
    // MARK: - Private Init
    private init() {
        // Offline persistence etkinleştir
        enableOfflinePersistence()
    }
    
    // MARK: - Offline Persistence Setup
    private func enableOfflinePersistence() {
        let settings = FirestoreSettings()
        
        // Yeni Firebase sürümü için güncellenmiş ayarlar
        if #available(iOS 13.0, *) {
            // NSNumber olarak cache boyutu belirle
            let cacheSize = NSNumber(value: 100 * 1024 * 1024) // 100MB
            settings.cacheSettings = PersistentCacheSettings(sizeBytes: cacheSize)
        } else {
            // iOS 13 altı için fallback
#if compiler(>=5.7)
            settings.cacheSizeBytes = 100 * 1024 * 1024
#endif
        }
        
        db.settings = settings
        
        
    }
}

// MARK: - BookTemplate Operations
extension FirebaseService {
    
    /// Tüm kitap şablonlarını getir
    func fetchBookTemplates() -> AnyPublisher<[BookTemplate], Error> {
        return Future<[BookTemplate], Error> { promise in
            self.db.collection(Collections.bookTemplates)
                .whereField("isDeleted", isEqualTo: false)  // Sadece silinmemişleri getir
                .order(by: "title")
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let templates = snapshot?.documents.compactMap { document in
                        try? document.data(as: BookTemplate.self)
                    } ?? []
                    
                    promise(.success(templates))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Yeni kitap şablonu ekle
    func addBookTemplate(_ template: BookTemplate) -> AnyPublisher<String, Error> {
        return Future<String, Error> { promise in
            do {
                let docRef = try self.db.collection(Collections.bookTemplates).addDocument(from: template)
                promise(.success(docRef.documentID))
            } catch {
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
    
    
    /// Kitap şablonu güncelle
    func updateBookTemplate(_ template: BookTemplate) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            guard let id = template.id else {
                promise(.failure(FirebaseError.invalidDocumentID))
                return
            }
            
            do {
                try self.db.collection(Collections.bookTemplates).document(id).setData(from: template)
                promise(.success(()))
            } catch {
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
}

// MARK: - BookCopy Operations
extension FirebaseService {
    
    /// Belirli kitap şablonuna ait kopyaları getir
    func fetchBookCopies(for bookTemplateId: String) -> AnyPublisher<[BookCopy], Error> {
        return Future<[BookCopy], Error> { promise in
            self.db.collection(Collections.bookCopies)
                .whereField("bookTemplateId", isEqualTo: bookTemplateId)
                .whereField("isDeleted", isEqualTo: false)  // Sadece silinmemişleri getir
                .order(by: "copyNumber")
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let copies = snapshot?.documents.compactMap { document in
                        try? document.data(as: BookCopy.self)
                    } ?? []
                    
                    promise(.success(copies))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Tüm kitap kopyalarını getir
    func fetchAllBookCopies() -> AnyPublisher<[BookCopy], Error> {
        return Future<[BookCopy], Error> { promise in
            self.db.collection(Collections.bookCopies)
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let copies = snapshot?.documents.compactMap { document in
                        try? document.data(as: BookCopy.self)
                    } ?? []
                    
                    promise(.success(copies))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Firestore'daki en yüksek bookId'yi al ve bir fazlasını döndür
    func getNextBookId() -> AnyPublisher<Int, Error> {
        return Future<Int, Error> { promise in
            self.db.collection(Collections.bookCopies)
                .order(by: "bookId", descending: true)
                .limit(to: 1)
                .getDocuments { snapshot, error in
                    if let error = error {
                        print("❌ getNextBookId hatası: \(error.localizedDescription)")
                        promise(.failure(error))
                        return
                    }
                    
                    // BookCopy modelini decode et
                    if let firstDoc = snapshot?.documents.first,
                       let bookCopy = try? firstDoc.data(as: BookCopy.self) {
                        let nextId = bookCopy.bookId + 1
                        print("📊 Son bookId: \(bookCopy.bookId), Sonraki: \(nextId)")
                        promise(.success(nextId))
                    } else {
                        // Hiç kopya yoksa 1'den başla
                        print("📊 Hiç kopya yok, bookId 1'den başlatılıyor")
                        promise(.success(1))
                    }
                }
        }.eraseToAnyPublisher()
    }
    
    
    
    /// Barkod ile kitap kopyası ara
    func findBookCopy(by barcode: String) -> AnyPublisher<BookCopy?, Error> {
        return Future<BookCopy?, Error> { promise in
            self.db.collection(Collections.bookCopies)
                .whereField("barcode", isEqualTo: barcode)
                .limit(to: 1)
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let copy = snapshot?.documents.first.flatMap { document in
                        try? document.data(as: BookCopy.self)
                    }
                    
                    promise(.success(copy))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Yeni kitap kopyası ekle
    func addBookCopy(_ copy: BookCopy) -> AnyPublisher<String, Error> {
        return Future<String, Error> { promise in
            do {
                let docRef = try self.db.collection(Collections.bookCopies).addDocument(from: copy)
                promise(.success(docRef.documentID))
            } catch {
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
    /// Kitap kopyasını güncelle
    func updateBookCopy(_ copy: BookCopy) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            guard let id = copy.id else {
                promise(.failure(FirebaseError.invalidDocumentID))
                return
            }
            
            do {
                try self.db.collection(Collections.bookCopies).document(id).setData(from: copy)
                promise(.success(()))
            } catch {
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
}

// MARK: - Student Operations
extension FirebaseService {
    
    /// Tüm öğrencileri getir
    func fetchStudents() -> AnyPublisher<[Student], Error> {
        return Future<[Student], Error> { promise in
            self.db.collection(Collections.students)
                .whereField("isDeleted", isEqualTo: false)  // Sadece silinmemişleri getir
                .order(by: "name")
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let students = snapshot?.documents.compactMap { document in
                        try? document.data(as: Student.self)
                    } ?? []
                    
                    promise(.success(students))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Öğrenci numarası ile öğrenci ara
    func findStudent(by studentNumber: String) -> AnyPublisher<Student?, Error> {
        return Future<Student?, Error> { promise in
            self.db.collection(Collections.students)
                .whereField("studentNumber", isEqualTo: studentNumber)
                .limit(to: 1)
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let student = snapshot?.documents.first.flatMap { document in
                        try? document.data(as: Student.self)
                    }
                    
                    promise(.success(student))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Yeni öğrenci ekle
    func addStudent(_ student: Student) -> AnyPublisher<String, Error> {
        return Future<String, Error> { promise in
            do {
                let docRef = try self.db.collection(Collections.students).addDocument(from: student)
                promise(.success(docRef.documentID))
            } catch {
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
    /// Öğrenci güncelle
    func updateStudent(_ student: Student) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            guard let id = student.id else {
                promise(.failure(FirebaseError.invalidDocumentID))
                return
            }
            
            do {
                try self.db.collection(Collections.students).document(id).setData(from: student)
                promise(.success(()))
            } catch {
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
    
}

// MARK: - BorrowedBook Operations
extension FirebaseService {
    
    /// Tüm ödünç kayıtlarını getir
    func fetchBorrowedBooks() -> AnyPublisher<[BorrowedBook], Error> {
        return Future<[BorrowedBook], Error> { promise in
            self.db.collection(Collections.borrowedBooks)
                .order(by: "borrowDate", descending: true)
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let borrowedBooks = snapshot?.documents.compactMap { document in
                        try? document.data(as: BorrowedBook.self)
                    } ?? []
                    
                    promise(.success(borrowedBooks))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Aktif ödünç kayıtlarını getir (henüz iade edilmemiş)
    func fetchActiveBorrowedBooks() -> AnyPublisher<[BorrowedBook], Error> {
        return Future<[BorrowedBook], Error> { promise in
            self.db.collection(Collections.borrowedBooks)
                .whereField("isReturned", isEqualTo: false)
                .order(by: "dueDate")
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let borrowedBooks = snapshot?.documents.compactMap { document in
                        try? document.data(as: BorrowedBook.self)
                    } ?? []
                    
                    promise(.success(borrowedBooks))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Gecikmiş kitapları getir
    func fetchOverdueBooks() -> AnyPublisher<[BorrowedBook], Error> {
        return Future<[BorrowedBook], Error> { promise in
            let now = Timestamp()
            
            self.db.collection(Collections.borrowedBooks)
                .whereField("isReturned", isEqualTo: false)
                .whereField("dueDate", isLessThan: now)
                .order(by: "dueDate")
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let overdueBooks = snapshot?.documents.compactMap { document in
                        try? document.data(as: BorrowedBook.self)
                    } ?? []
                    
                    promise(.success(overdueBooks))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Öğrencinin aktif ödünç kayıtlarını getir
    func fetchStudentActiveBorrowedBooks(studentId: String) -> AnyPublisher<[BorrowedBook], Error> {
        return Future<[BorrowedBook], Error> { promise in
            self.db.collection(Collections.borrowedBooks)
                .whereField("studentId", isEqualTo: studentId)
                .whereField("isReturned", isEqualTo: false)
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let borrowedBooks = snapshot?.documents.compactMap { document in
                        try? document.data(as: BorrowedBook.self)
                    } ?? []
                    
                    promise(.success(borrowedBooks))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Yeni ödünç kaydı oluştur
    func createBorrowRecord(_ borrowedBook: BorrowedBook) -> AnyPublisher<String, Error> {
        return Future<String, Error> { promise in
            do {
                let docRef = try self.db.collection(Collections.borrowedBooks).addDocument(from: borrowedBook)
                promise(.success(docRef.documentID))
            } catch {
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
    /// Kitap iade işlemi - ödünç kaydını güncelle
    func returnBook(borrowedBookId: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            let returnData: [String: Any] = [
                "isReturned": true,
                "returnDate": Timestamp()
            ]
            
            self.db.collection(Collections.borrowedBooks)
                .document(borrowedBookId)
                .updateData(returnData) { error in
                    if let error = error {
                        promise(.failure(error))
                    } else {
                        promise(.success(()))
                    }
                }
        }.eraseToAnyPublisher()
    }
}

// MARK: - AdminUser Operations
extension FirebaseService {
    
    /// Tüm admin kullanıcılarını getir
    func fetchAdminUsers() -> AnyPublisher<[AdminUser], Error> {
        return Future<[AdminUser], Error> { promise in
            self.db.collection(Collections.adminUsers)
                .order(by: "createdAt")
                .getDocuments { snapshot, error in
                    if let error = error {
                        print("❌ fetchAdminUsers hatası: \(error.localizedDescription)")
                        promise(.failure(error))
                        return
                    }
                    
                    let adminUsers = snapshot?.documents.compactMap { document in
                        try? document.data(as: AdminUser.self)
                    } ?? []
                    
                    print("✅ fetchAdminUsers başarılı: \(adminUsers.count) admin")
                    promise(.success(adminUsers))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Onay bekleyen adminleri getir
    func fetchPendingAdmins() -> AnyPublisher<[AdminUser], Error> {
        return Future<[AdminUser], Error> { promise in
            self.db.collection(Collections.adminUsers)
                .whereField("isApproved", isEqualTo: false)
                .whereField("isSuperAdmin", isEqualTo: false)
                .order(by: "createdAt")
                .getDocuments { snapshot, error in
                    if let error = error {
                        print("❌ fetchPendingAdmins hatası: \(error.localizedDescription)")
                        // Eğer index yoksa, hata mesajında link olacak
                        print("💡 Index oluşturmak için hata mesajındaki linke tıklayın")
                        promise(.failure(error))
                        return
                    }
                    
                    let pendingAdmins = snapshot?.documents.compactMap { document in
                        try? document.data(as: AdminUser.self)
                    } ?? []
                    
                    print("✅ fetchPendingAdmins başarılı: \(pendingAdmins.count) bekleyen")
                    promise(.success(pendingAdmins))
                }
        }.eraseToAnyPublisher()
    }
    
    
    /// Admin kullanıcı ekle/güncelle
    func saveAdminUser(_ adminUser: AdminUser) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            
            guard let adminId = adminUser.id else {
                print("❌ saveAdminUser: Güncellenecek adminin ID'si (documentID) bulunamadı.")
                promise(.failure(FirebaseError.invalidDocumentID))
                return
            }
            
            do {
                // DOĞRU HEDEF:
                // 'adminId' kullanarak doğru adminin belgesini güncelle.
                try self.db.collection(Collections.adminUsers).document(adminId).setData(from: adminUser)
                print("✅ saveAdminUser başarılı (Güncellenen: \(adminId))")
                promise(.success(()))
            } catch {
                print("❌ saveAdminUser hatası: \(error.localizedDescription)")
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
    /// Admin onaylama işlemi
    func approveAdmin(adminId: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            self.db.collection(Collections.adminUsers)
                .document(adminId)
                .updateData(["isApproved": true]) { error in
                    if let error = error {
                        print("❌ approveAdmin hatası: \(error.localizedDescription)")
                        promise(.failure(error))
                    } else {
                        print("✅ approveAdmin başarılı: \(adminId)")
                        promise(.success(()))
                    }
                }
        }.eraseToAnyPublisher()
    }
    
    /// Admin kullanıcıyı sil
    func deleteAdminUser(adminId: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            self.db.collection(Collections.adminUsers).document(adminId).delete { error in
                if let error = error {
                    print("❌ deleteAdminUser hatası: \(error.localizedDescription)")
                    promise(.failure(error))
                } else {
                    print("✅ deleteAdminUser başarılı: \(adminId)")
                    promise(.success(()))
                }
            }
        }.eraseToAnyPublisher()
    }
    
    /// Kullanıcı bilgilerini getir
    func fetchAdminUser(userId: String) -> AnyPublisher<AdminUser?, Error> {
        return Future<AdminUser?, Error> { promise in
            self.db.collection(Collections.adminUsers)
                .document(userId)
                .getDocument { document, error in
                    if let error = error {
                        print("❌ fetchAdminUser hatası: \(error.localizedDescription)")
                        promise(.failure(error))
                        return
                    }
                    
                    let adminUser = try? document?.data(as: AdminUser.self)
                    print("✅ fetchAdminUser başarılı: \(adminUser?.displayName ?? "nil")")
                    promise(.success(adminUser))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Tüm süper admin sayısını getir
    func fetchSuperAdminCount() -> AnyPublisher<Int, Error> {
        return Future<Int, Error> { promise in
            self.db.collection(Collections.adminUsers)
                .whereField("isSuperAdmin", isEqualTo: true)
                .getDocuments { snapshot, error in
                    if let error = error {
                        print("❌ fetchSuperAdminCount hatası: \(error.localizedDescription)")
                        promise(.failure(error))
                        return
                    }
                    
                    let count = snapshot?.documents.count ?? 0
                    print("✅ fetchSuperAdminCount başarılı: \(count) süper admin")
                    promise(.success(count))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Onay bekleyen adminleri gerçek zamanlı dinle
    func listenToPendingAdmins() -> AnyPublisher<[AdminUser], Error> {
        let subject = PassthroughSubject<[AdminUser], Error>()
        
        _ = db.collection(Collections.adminUsers)
            .whereField("isApproved", isEqualTo: false)
            .whereField("isSuperAdmin", isEqualTo: false)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    subject.send(completion: .failure(error))
                    return
                }
                
                let pendingAdmins = snapshot?.documents.compactMap { document in
                    try? document.data(as: AdminUser.self)
                } ?? []
                
                subject.send(pendingAdmins)
            }
        
        return subject.eraseToAnyPublisher()
    }
}

// MARK: - App Settings Operations
extension FirebaseService {
    
    /// Uygulama ayarlarını getir
    func fetchAppSettings() -> AnyPublisher<AppSettings?, Error> {
        return Future<AppSettings?, Error> { promise in
            self.db.collection(Collections.appSettings)
                .document("main")
                .getDocument { document, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    let settings = try? document?.data(as: AppSettings.self)
                    promise(.success(settings))
                }
        }.eraseToAnyPublisher()
    }
    
    /// Uygulama ayarlarını güncelle
    func updateAppSettings(_ settings: AppSettings) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            do {
                try self.db.collection(Collections.appSettings)
                    .document("main")
                    .setData(from: settings)
                promise(.success(()))
            } catch {
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
}

// MARK: - First Launch Data Loading
extension FirebaseService {
    
    /// JSON dosyasından kitapları yükle (sadece ilk kurulumda)
    func loadBooksFromJSON() -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            guard let path = Bundle.main.path(forResource: "books", ofType: "json"),
                  let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else {
                promise(.failure(FirebaseError.dataNotFound))
                return
            }
            
            do {
                let booksData = try JSONDecoder().decode([BookData].self, from: data)
                
                // 1. Başlığı boş olanları filtrele
                let validBooks = booksData.filter { !($0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
                print("📊 Toplam: \(booksData.count), Geçerli Kitap: \(validBooks.count)")
                
                let group = DispatchGroup()
                var hasError = false
                var lastError: Error?
                
                for (index, bookData) in validBooks.enumerated() {
                    group.enter()
                    
                    // --- KRİTİK DÜZELTME: ID ve ISBN YÖNETİMİ ---
                    
                    // 1. Book ID'yi sıralı olarak garanti et
                    let bookId = index + 1
                    
                    // 2. ISBN Temizliği: Sadece rakamları al (Tire, boşluk, harf silinir)
                    let rawISBN = bookData.isbn
                    let cleanISBN = rawISBN.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                    
                    // 3. Barkod Belirleme Stratejisi
                    // Eğer temizlenmiş ISBN boşsa veya geçersizse, otomatik LIB barkodu kullan
                    // BarcodeGenerator'a 'isbn' parametresi olarak bunu göndereceğiz, böylece tek kopya olsa bile barkodu dolu olacak.
                    let finalBarcodeToUse: String
                    if cleanISBN.count >= 10 { // Geçerli bir ISBN uzunluğu varsa
                        finalBarcodeToUse = cleanISBN
                    } else {
                        // ISBN yoksa veya bozuksa: LIB formatı üret (LIB + 001 + 001)
                        print("⚠️ Kitap ID: \(bookId) ('\(bookData.title)') için ISBN geçersiz. Otomatik LIB barkodu atandı.")
                        finalBarcodeToUse = "LIB\(String(format: "%03d", bookId))001"
                    }
                    
                    // BookTemplate oluştur
                    let template = BookTemplate(
                        title: bookData.title,
                        author: bookData.author,
                        isbn: finalBarcodeToUse, // Temizlenmiş veya üretilmiş barkodu kaydet
                        publisher: bookData.publisher,
                        editor: bookData.editor,
                        category: bookData.category,
                        description: bookData.description
                    )
                    
                    
                    // BookTemplate'i ekle ve ID'yi al
                    do {
                        let docRef = try self.db.collection(Collections.bookTemplates).addDocument(from: template)
                        let realBookTemplateId = docRef.documentID
                        
                        // Firestore yazma işlemi tamamlanınca
                        docRef.getDocument { document, error in
                            defer { group.leave() }
                            
                            if let error = error {
                                print("❌ Template hatası (\(bookData.title)): \(error.localizedDescription)")
                                hasError = true; lastError = error
                                return
                            }
                            
                            // 3. Kopyaları Oluştur
                            // cleanISBN yerine finalBarcodeToUse gönderiyoruz.
                            // Böylece BarcodeGenerator "tek kopya" olsa bile dolu bir string alıyor.
                            let copies = BarcodeGenerator.createBookCopies(
                                bookId: bookId,
                                isbn: finalBarcodeToUse,
                                copyCount: bookData.copyCount,
                                bookTemplateId: realBookTemplateId
                            )
                            
                            if copies.isEmpty {
                                print("❌ HATA: '\(bookData.title)' için kopya üretilemedi! (ID: \(bookId))")
                            }
                            
                            // Kopyaları ekle
                            for copy in copies {
                                group.enter()
                                do {
                                    try self.db.collection(Collections.bookCopies).addDocument(from: copy) { error in
                                        if let error = error {
                                            hasError = true
                                            lastError = error
                                        }
                                        group.leave()
                                    }
                                } catch {
                                    hasError = true
                                    lastError = error
                                    group.leave()
                                }
                            }
                        }
                    } catch {
                        hasError = true
                        lastError = error
                        group.leave()
                    }
                }
                
                group.notify(queue: .main) {
                    if hasError, let error = lastError {
                        print("❌ Yükleme hatalarla tamamlandı.")
                        promise(.failure(error))
                    } else {
                        print("✅✅✅ Tüm kitaplar (\(validBooks.count) adet) başarıyla yüklendi!")
                        promise(.success(()))
                    }
                }
                
            } catch {
                print("❌ JSON Decode Hatası: \(error)")
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
    /// İlk kurulum kontrolü ve veri yükleme
    func checkAndPerformFirstLaunchSetup() -> AnyPublisher<Bool, Error> {
        return Future<Bool, Error> { promise in
            // Uygulama ayarlarını kontrol et
            self.fetchAppSettings()
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(_) = completion {
                            // Ayarlar bulunamadı, ilk kurulum gerekli
                            promise(.success(true))
                        }
                    },
                    receiveValue: { settings in
                        if let settings = settings, settings.isFirstLaunch {
                            promise(.success(true))
                        } else {
                            promise(.success(false))
                        }
                    }
                )
                .store(in: &self.cancellables)
        }.eraseToAnyPublisher()
    }
    
    /// İlk kurulum işlemlerini tamamla
    func completeFirstLaunchSetup() -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            var settings = AppSettings()
            settings.markFirstLaunchComplete()
            
            self.updateAppSettings(settings)
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(let error) = completion {
                            promise(.failure(error))
                        }
                    },
                    receiveValue: { _ in
                        promise(.success(()))
                    }
                )
                .store(in: &self.cancellables)
        }.eraseToAnyPublisher()
    }
}

// MARK: - Trash & Restore Operations (Dosyanın sonuna, class içine ekle)
extension FirebaseService {
    
    // --- SİLME İŞLEMLERİ (SOFT DELETE GÜNCELLEMELERİ) ---
    // Bu fonksiyonlar mevcut delete fonksiyonlarının YERİNE geçmeli veya içlerini bu şekilde güncellemelisin.
    
    // Kitap Şablonunu Çöpe At
    func deleteBookTemplate(id: String) -> AnyPublisher<Void, Error> {
        return softDelete(collection: Collections.bookTemplates, documentId: id)
    }
    
    // Öğrenciyi Çöpe At
    func deleteStudent(id: String) -> AnyPublisher<Void, Error> {
        return softDelete(collection: Collections.students, documentId: id)
    }
    
    // Kopyayı Çöpe At
    func deleteBookCopy(id: String) -> AnyPublisher<Void, Error> {
        return softDelete(collection: Collections.bookCopies, documentId: id)
    }
    
    // --- YENİ EKLENEN FONKSİYONLAR ---
    
    // Silinmiş Kitapları Getir (Çöp Kutusu İçin)
    func fetchDeletedBookTemplates() -> AnyPublisher<[BookTemplate], Error> {
        return Future<[BookTemplate], Error> { promise in
            self.db.collection(Collections.bookTemplates)
                .whereField("isDeleted", isEqualTo: true)
                .order(by: "deletedAt", descending: true)
                .getDocuments { snapshot, error in
                    if let error = error { promise(.failure(error)); return }
                    let items = snapshot?.documents.compactMap { try? $0.data(as: BookTemplate.self) } ?? []
                    promise(.success(items))
                }
        }.eraseToAnyPublisher()
    }
    
    // Silinmiş Öğrencileri Getir
    func fetchDeletedStudents() -> AnyPublisher<[Student], Error> {
        return Future<[Student], Error> { promise in
            self.db.collection(Collections.students)
                .whereField("isDeleted", isEqualTo: true)
                .order(by: "deletedAt", descending: true)
                .getDocuments { snapshot, error in
                    if let error = error { promise(.failure(error)); return }
                    let items = snapshot?.documents.compactMap { try? $0.data(as: Student.self) } ?? []
                    promise(.success(items))
                }
        }.eraseToAnyPublisher()
    }
    
    // Kitap Şablonunu ve Kopyalarını Geri Yükle (Cascading Restore)
    func restoreBookTemplate(id: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            let batch = self.db.batch()
            
            // 1. Önce Kitap Şablonunu geri getirme işlemini batch'e ekle
            let templateRef = self.db.collection(Collections.bookTemplates).document(id)
            batch.updateData(["isDeleted": false, "deletedAt": FieldValue.delete()], forDocument: templateRef)
            
            // 2. Şimdi bu kitaba ait SİLİNMİŞ kopyaları bul
            self.db.collection(Collections.bookCopies)
                .whereField("bookTemplateId", isEqualTo: id)
                .whereField("isDeleted", isEqualTo: true)
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    // 3. Her bir kopyayı geri getirme işlemini batch'e ekle
                    snapshot?.documents.forEach { doc in
                        let copyRef = self.db.collection(Collections.bookCopies).document(doc.documentID)
                        batch.updateData(["isDeleted": false, "deletedAt": FieldValue.delete()], forDocument: copyRef)
                    }
                    
                    // 4. Tüm işlemleri tek seferde uygula
                    batch.commit { error in
                        if let error = error {
                            print("❌ Geri yükleme hatası: \(error.localizedDescription)")
                            promise(.failure(error))
                        } else {
                            print("✅ Kitap ve \(snapshot?.documents.count ?? 0) kopyası geri yüklendi.")
                            promise(.success(()))
                        }
                    }
                }
        }.eraseToAnyPublisher()
    }
    
    func restoreStudent(id: String) -> AnyPublisher<Void, Error> {
        return restoreItem(collection: Collections.students, documentId: id)
    }
    
    // --- KALICI SİLME (HARD DELETE) ---
    
    // Kitap Şablonunu ve Kopyalarını Kalıcı Olarak Sil (Cascading Delete)
    func permanentlyDeleteBookTemplate(id: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            let batch = self.db.batch()
            
            // 1. Şablonu sil
            let templateRef = self.db.collection(Collections.bookTemplates).document(id)
            batch.deleteDocument(templateRef)
            
            // 2. Kopyaları bul (Hem silinmiş hem silinmemiş hepsi gitmeli)
            self.db.collection(Collections.bookCopies)
                .whereField("bookTemplateId", isEqualTo: id)
                .getDocuments { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    // 3. Kopyaları silme listesine ekle
                    snapshot?.documents.forEach { doc in
                        let copyRef = self.db.collection(Collections.bookCopies).document(doc.documentID)
                        batch.deleteDocument(copyRef)
                    }
                    
                    // 4. Commit
                    batch.commit { error in
                        if let error = error {
                            promise(.failure(error))
                        } else {
                            print("🔥 Kitap ve tüm kopyaları kalıcı olarak silindi.")
                            promise(.success(()))
                        }
                    }
                }
        }.eraseToAnyPublisher()
    }
    
    // Öğrenciyi Kalıcı Olarak Sil
    func permanentlyDeleteStudent(id: String) -> AnyPublisher<Void, Error> {
        return hardDelete(collection: Collections.students, documentId: id)
    }
    
    
    // --- YARDIMCI METOTLAR ---
    
    private func softDelete(collection: String, documentId: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            let updateData: [String: Any] = [
                "isDeleted": true,
                "deletedAt": Timestamp()
            ]
            self.db.collection(collection).document(documentId).updateData(updateData) { error in
                if let error = error { promise(.failure(error)) } else { promise(.success(())) }
            }
        }.eraseToAnyPublisher()
    }
    
    private func restoreItem(collection: String, documentId: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            let updateData: [String: Any] = [
                "isDeleted": false,
                "deletedAt": FieldValue.delete()
            ]
            self.db.collection(collection).document(documentId).updateData(updateData) { error in
                if let error = error { promise(.failure(error)) } else { promise(.success(())) }
            }
        }.eraseToAnyPublisher()
    }
    
    /// Hard Delete (Kalıcı Olarak Sil)
    func hardDelete(collection: String, documentId: String) -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { promise in
            self.db.collection(collection).document(documentId).delete { error in
                if let error = error { promise(.failure(error)) }
                else { promise(.success(())) }
            }
        }.eraseToAnyPublisher()
    }
    
    /// Bir kitap şablonuna ait silinmiş kopya sayısını getirir (Aggregation Query)
    func getDeletedCopyCount(for templateId: String) -> AnyPublisher<Int, Error> {
        return Future<Int, Error> { promise in
            self.db.collection(Collections.bookCopies)
                .whereField("bookTemplateId", isEqualTo: templateId)
                .whereField("isDeleted", isEqualTo: true)
                .count // Aggregation query
                .getAggregation(source: .server) { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                    } else {
                        let count = snapshot?.count.intValue ?? 0
                        promise(.success(count))
                    }
                }
        }.eraseToAnyPublisher()
    }
    
    
}

// MARK: - Firebase Error Types
enum FirebaseError: Error, LocalizedError {
    case invalidDocumentID
    case networkError
    case authenticationRequired
    case permissionDenied
    case dataNotFound
    case documentAlreadyExists
    case invalidData
    
    var errorDescription: String? {
        switch self {
        case .invalidDocumentID:
            return "Geçersiz doküman ID'si"
        case .networkError:
            return "Ağ bağlantı hatası"
        case .authenticationRequired:
            return "Kimlik doğrulama gerekli"
        case .permissionDenied:
            return "Erişim izni yok"
        case .dataNotFound:
            return "Veri bulunamadı"
        case .documentAlreadyExists:
            return "Doküman zaten mevcut"
        case .invalidData:
            return "Geçersiz veri formatı"
        }
    }
}
