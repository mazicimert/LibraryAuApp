import Foundation
import Combine
import SwiftUI

// YENİ: Listede göstermek için özel model
struct TrashBookItem: Identifiable {
    let book: BookTemplate
    let copyCount: Int
    var id: String? { book.id }
}

@MainActor
class TrashViewModel: ObservableObject {
    // Değişiklik: Artık TrashBookItem tutuyoruz
    @Published var deletedBooks: [TrashBookItem] = []
    @Published var deletedStudents: [Student] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let firebaseService = FirebaseService.shared
    private var cancellables = Set<AnyCancellable>()
    
    func fetchAllTrash() {
        isLoading = true
        errorMessage = nil
        
        // 1. Öğrencileri Çek
        let studentsPublisher = firebaseService.fetchDeletedStudents()
        
        // 2. Kitapları Çek
        let booksPublisher = firebaseService.fetchDeletedBookTemplates()
        
        Publishers.Zip(booksPublisher, studentsPublisher)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.isLoading = false
                    self?.errorMessage = error.localizedDescription
                }
            } receiveValue: { [weak self] (books, students) in
                self?.deletedStudents = students
                
                // 3. Kitapları aldıktan sonra, her biri için kopya sayısını öğrenmemiz lazım
                self?.fetchCopyCountsForBooks(books)
            }
            .store(in: &cancellables)
    }
    
    // Her kitap için tek tek kopya sayısını soran fonksiyon
    private func fetchCopyCountsForBooks(_ books: [BookTemplate]) {
        // Eğer hiç kitap yoksa işlemi bitir
        guard !books.isEmpty else {
            self.deletedBooks = []
            self.isLoading = false
            return
        }
        
        // Her kitap için bir publisher oluştur
        let countPublishers = books.map { book in
            firebaseService.getDeletedCopyCount(for: book.id ?? "")
                .map { count in
                    TrashBookItem(book: book, copyCount: count)
                }
                .eraseToAnyPublisher() // Tür dönüşümü
        }
        
        // Tüm publisher'ları birleştir ve bekle
        Publishers.MergeMany(countPublishers)
            .collect()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] _ in
                    self?.isLoading = false
                },
                receiveValue: { [weak self] items in
                    // Tarihe göre sırala (En son silinen en üstte)
                    self?.deletedBooks = items.sorted {
                        ($0.book.deletedAt?.dateValue() ?? Date()) > ($1.book.deletedAt?.dateValue() ?? Date())
                    }
                }
            )
            .store(in: &cancellables)
    }
    
    func restoreBook(_ item: TrashBookItem) {
        guard let id = item.book.id else { return }
        
        firebaseService.restoreBookTemplate(id: id)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] _ in
                    self?.deletedBooks.removeAll { $0.id == id }
                }
            )
            .store(in: &cancellables)
    }
    
    func restoreStudent(_ student: Student) {
        guard let id = student.id else { return }
        
        firebaseService.restoreStudent(id: id)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] _ in
                    self?.deletedStudents.removeAll { $0.id == id }
                }
            )
            .store(in: &cancellables)
    }
    
    func deleteBookPermanently(_ item: TrashBookItem) {
        guard let id = item.book.id else { return }
        
        firebaseService.permanentlyDeleteBookTemplate(id: id)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] _ in
                    self?.deletedBooks.removeAll { $0.id == id }
                }
            )
            .store(in: &cancellables)
    }
    
    func deleteStudentPermanently(_ student: Student) {
        guard let id = student.id else { return }
        
        firebaseService.permanentlyDeleteStudent(id: id)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] _ in
                    self?.deletedStudents.removeAll { $0.id == id }
                }
            )
            .store(in: &cancellables)
    }
}
