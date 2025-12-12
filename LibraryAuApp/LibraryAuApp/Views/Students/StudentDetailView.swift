//
//  StudentDetailView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 15.10.2025.
//

import SwiftUI
import Combine

// MARK: - Helper Models
// Ödünç kaydı ve Kitap detayını bir arada tutan yapı
struct BorrowInfoModel: Identifiable {
    let id = UUID()
    let borrowRecord: BorrowedBook
    let bookCopy: BookCopy?
    let bookTemplate: BookTemplate?
    
    var bookTitle: String { bookTemplate?.title ?? "Bilinmeyen Kitap" }
    var bookAuthor: String { bookTemplate?.author ?? "" }
    var barcode: String { bookCopy?.barcode ?? "-" }
}

// MARK: - StudentDetailViewModel
@MainActor
class StudentDetailViewModel: ObservableObject {
    @Published var activeBorrows: [BorrowInfoModel] = []
    @Published var historyBorrows: [BorrowInfoModel] = []
    @Published var isLoading = false
    
    private let firebaseService = FirebaseService.shared
    private var cancellables = Set<AnyCancellable>()
    
    func loadData(for studentId: String) {
        isLoading = true
        
        firebaseService.fetchBorrowedBooks()
            .flatMap { [weak self] allBorrows -> AnyPublisher<([BorrowedBook], [BookCopy], [BookTemplate]), Error> in
                guard let self = self else { return Empty().eraseToAnyPublisher() }
                
                // Bu öğrenciye ait kayıtları filtrele
                let studentBorrows = allBorrows.filter { $0.studentId == studentId }
                
                
                return Publishers.Zip3(
                    Just(studentBorrows).setFailureType(to: Error.self),
                    self.firebaseService.fetchAllBookCopies(),
                    self.firebaseService.fetchBookTemplates()
                )
                .eraseToAnyPublisher()
            }
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        print("❌ Detay yükleme hatası: \(error.localizedDescription)")
                    }
                },
                receiveValue: { [weak self] (studentBorrows, allCopies, allTemplates) in
                    self?.processBorrows(
                        borrows: studentBorrows,
                        copies: allCopies,
                        templates: allTemplates
                    )
                }
            )
            .store(in: &cancellables)
    }
    
    private func processBorrows(borrows: [BorrowedBook], copies: [BookCopy], templates: [BookTemplate]) {
        var active: [BorrowInfoModel] = []
        var history: [BorrowInfoModel] = []
        
        for record in borrows {
            // Eşleşen kopyayı bul
            let copy = copies.first(where: { $0.id == record.bookCopyId })
            // Eşleşen şablonu bul
            let template = templates.first(where: { $0.id == copy?.bookTemplateId })
            
            let infoModel = BorrowInfoModel(
                borrowRecord: record,
                bookCopy: copy,
                bookTemplate: template
            )
            
            if record.isReturned {
                history.append(infoModel)
            } else {
                active.append(infoModel)
            }
        }
        
        // Tarihe göre sırala (En yeni en üstte)
        self.activeBorrows = active.sorted { $0.borrowRecord.dueDate.dateValue() < $1.borrowRecord.dueDate.dateValue() }
        self.historyBorrows = history.sorted { ($0.borrowRecord.returnDate?.dateValue() ?? Date()) > ($1.borrowRecord.returnDate?.dateValue() ?? Date()) }
    }
}

// MARK: - StudentDetailView
struct StudentDetailView: View {
    let student: Student
    @StateObject private var viewModel = StudentDetailViewModel()
    
    var body: some View {
        ZStack {
            Color.clear
            
            if viewModel.isLoading {
                ProgressView("Bilgiler Yükleniyor...")
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        
                        // Öğrenci Profil Bilgileri
                        studentProfileSection
                        
                        Divider()
                        
                        // Aktif Ödünç Kitaplar
                        activeBorrowsSection
                        
                        Divider()
                        
                        // Ödünç Geçmişi
                        borrowHistorySection
                        
                        Spacer()
                    }
                    .padding()
                }
            }
        }
        .ankaraBackground()
        .navigationTitle("Öğrenci Detayı")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let id = student.id {
                viewModel.loadData(for: id)
            }
        }
    }
    
    // MARK: - Sections
    
    private var studentProfileSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Profil Başlığı
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [Color.ankaraSuccess, Color.ankaraSuccess.opacity(0.6)]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)
                        .shadow(color: Color.ankaraSuccess.opacity(0.3), radius: 5, x: 0, y: 3)
                    
                    Text(student.name.prefix(1).uppercased())
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(student.fullName)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    HStack {
                        Image(systemName: "number")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(student.studentNumber)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .monospacedDigit()
                    }
                    
                    HStack {
                        Image(systemName: "calendar")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("Kayıt: \(student.createdAt.dateValue().turkishDateString)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
            }
            
            // İletişim Bilgileri Kartı
            HStack {
                Image(systemName: "envelope.circle.fill")
                    .font(.title2)
                    .foregroundColor(.ankaraSuccess)
                
                Text(student.email)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                
                Spacer()
                
                // Mail At Butonu
                Button(action: {
                    if let url = URL(string: "mailto:\(student.email)") {
                        UIApplication.shared.open(url)
                    }
                }) {
                    Text("Mail Gönder")
                        .font(.caption)
                        .fontWeight(.bold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.ankaraSuccess.opacity(0.1))
                        .foregroundColor(.ankaraSuccess)
                        .cornerRadius(12)
                }
            }
            .padding()
            .background(Color(.systemBackground).opacity(0.6))
            .cornerRadius(12)
        }
    }
    
    private var activeBorrowsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "book.fill")
                    .foregroundColor(.ankaraLightBlue)
                Text("Aktif Ödünçler")
                    .font(.headline)
                
                Spacer()
                
                if !viewModel.activeBorrows.isEmpty {
                    Text("\(viewModel.activeBorrows.count)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.ankaraLightBlue)
                        .cornerRadius(8)
                }
            }
            
            if viewModel.activeBorrows.isEmpty {
                EmptyStateRow(icon: "books.vertical", message: "Şu anda ödünç kitabı yok")
            } else {
                ForEach(viewModel.activeBorrows) { item in
                    BorrowInfoRow(item: item, isActive: true)
                }
            }
        }
    }
    
    private var borrowHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "clock.arrow.circlepath")
                    .foregroundColor(.gray)
                Text("Ödünç Geçmişi")
                    .font(.headline)
            }
            
            if viewModel.historyBorrows.isEmpty {
                EmptyStateRow(icon: "clock", message: "Geçmiş kayıt bulunamadı")
            } else {
                ForEach(viewModel.historyBorrows) { item in
                    BorrowInfoRow(item: item, isActive: false)
                }
            }
        }
    }
}

// MARK: - Subviews

struct EmptyStateRow: View {
    let icon: String
    let message: String
    
    var body: some View {
        HStack {
            Spacer()
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.largeTitle)
                    .foregroundColor(.gray.opacity(0.3))
                Text(message)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 20)
        .background(Color(.systemGray6).opacity(0.5))
        .cornerRadius(12)
    }
}

struct BorrowInfoRow: View {
    let item: BorrowInfoModel
    let isActive: Bool
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Kitap İkonu
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(statusColor.opacity(0.1))
                    .frame(width: 50, height: 70)
                
                Image(systemName: "book.closed.fill")
                    .font(.title2)
                    .foregroundColor(statusColor)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                // Kitap Başlığı
                Text(item.bookTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                
                // Yazar
                Text(item.bookAuthor)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                // Tarihler
                HStack(spacing: 12) {
                    // Alma Tarihi
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.down.circle")
                            .font(.caption2)
                            .foregroundColor(.green)
                        Text(item.borrowRecord.borrowDate.dateValue().formatted(date: .numeric, time: .omitted))
                            .font(.caption2)
                    }
                    
                    if isActive {
                        // Son Tarih / Kalan Gün
                        HStack(spacing: 4) {
                            Image(systemName: "hourglass")
                                .font(.caption2)
                                .foregroundColor(item.borrowRecord.isOverdue ? .red : .orange)
                            
                            if item.borrowRecord.isOverdue {
                                Text("\(item.borrowRecord.overdueDays) gün gecikmiş")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.red)
                            } else {
                                Text("\(item.borrowRecord.remainingDays) gün kaldı")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    } else {
                        // İade Tarihi
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.up.circle")
                                .font(.caption2)
                                .foregroundColor(.blue)
                            Text(item.borrowRecord.returnDate?.dateValue().formatted(date: .numeric, time: .omitted) ?? "-")
                                .font(.caption2)
                        }
                    }
                }
            }
            
            Spacer()
        }
        .padding(12)
        .background(Color(.systemBackground).opacity(0.7))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.03), radius: 3, x: 0, y: 1)
    }
    
    private var statusColor: Color {
        if isActive {
            return item.borrowRecord.isOverdue ? .red : .orange
        } else {
            return .green
        }
    }
}

// MARK: - Preview
struct StudentDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            StudentDetailView(
                student: Student(
                    name: "Ahmet",
                    surname: "Yılmaz",
                    studentNumber: "12345678",
                    email: "test@test.com"
                )
            )
        }
    }
}
