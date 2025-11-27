//
//  BorrowBookView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 22.10.2025.
//

import SwiftUI

// MARK: - BorrowBookView
// Kitap ödünç verme ekranı
struct BorrowBookView: View {
    
    // MARK: - Properties
    @ObservedObject var viewModel: BorrowingViewModel
    @Environment(\.dismiss) var dismiss
    @FocusState private var focusedField: BorrowField?
    @State private var showingBarcodeScanner = false
    @State private var showingStudentSearch = false
    @State private var showingBookSearch = false
    
    // MARK: - Body
    var body: some View {
        NavigationView {
            ZStack {
                // Arka plan rengi
                Color.clear
                    .ankaraBackground()
                Form {
                    
                    // Öğrenci Arama Bölümü
                    studentSearchSection
                    
                    // Kitap Arama Bölümü
                    bookSearchSection
                    
                    // Seçilen Bilgiler Özeti
                    if viewModel.selectedStudent != nil || viewModel.selectedBookTemplate != nil {
                        selectedItemsSection
                    }
                    
                    // Ödünç Kuralları Bilgisi
                    borrowingRulesSection
                    
                    // Validasyon ve Uyarılar
                    if !isFormValid {
                        validationSection
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Kitap Ödünç Ver")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Ödünç Ver") {
                        performBorrowOperation()
                    }
                    .disabled(!viewModel.isBorrowFormValid || viewModel.isBorrowingBook)
                }
                
                ToolbarItem(placement: .keyboard) {
                    keyboardToolbar
                }
            }
            .disabled(viewModel.isBorrowingBook)
            .overlay(
                Group {
                    if viewModel.isBorrowingBook {
                        LoadingOverlayView(message: "Kitap ödünç veriliyor...")
                    }
                }
            )
            .sheet(isPresented: $showingBarcodeScanner) {
                BarcodeScannerSheet { barcode in
                    viewModel.borrowBookBarcode = barcode
                    viewModel.searchBookByBarcode()
                }
            }
            .sheet(isPresented: $showingStudentSearch) {
                StudentSearchSheet { student in
                    viewModel.borrowStudentNumber = student.studentNumber
                    viewModel.selectedStudent = student
                }
            }
            .sheet(isPresented: $showingBookSearch) {
                BookSearchSheet { bookTemplate in
                    // Kitap seçildiğinde ilk müsait kopyayı bul
                    viewModel.selectBookFromTemplate(bookTemplate)
                    showingBookSearch = false
                }
            }
        }
    }
    
    // MARK: - Student Search Section
    private var studentSearchSection: some View {
        Section(
            header: Text("Öğrenci Bilgileri"),
            footer: Text("Öğrenci numarası 8 haneli olmalıdır")
        ) {
            // Öğrenci Numarası Girişi
            HStack {
                TextField("Öğrenci numarası (8 hane)", text: $viewModel.borrowStudentNumber)
                    .focused($focusedField, equals: .studentNumber)
                    .keyboardType(.numberPad)
                    .onSubmit {
                        if viewModel.borrowStudentNumber.count == 8 {
                            viewModel.searchStudent()
                        }
                    }
                    .onChange(of: viewModel.borrowStudentNumber) { oldValue, newValue in
                        // 8 haneden fazla girişi engelle
                        if newValue.count > 8 {
                            viewModel.borrowStudentNumber = String(newValue.prefix(8))
                            return
                        }
                        
                        // Sadece rakam girişine izin ver
                        let filtered = newValue.filter { $0.isNumber }
                        if filtered != newValue {
                            viewModel.borrowStudentNumber = filtered
                        }
                        
                        // Otomatik arama: Sadece tam 8 hane girildiğinde
                        if viewModel.borrowStudentNumber.count == 8 {
                            viewModel.searchStudent()
                        } else {
                            // 8 haneden az ise seçimi temizle
                            viewModel.selectedStudent = nil
                        }
                    }
                
                Button("Ara") {
                    viewModel.searchStudent()
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.borrowStudentNumber.count != 8)
                
                Button(action: { showingStudentSearch = true }) {
                    Image(systemName: "magnifyingglass")
                }
                .buttonStyle(.bordered)
            }
            
            // Seçilen Öğrenci Bilgisi
            if let student = viewModel.selectedStudent {
                StudentSelectedView(student: student)
            } else if !viewModel.borrowStudentNumber.isEmpty && viewModel.borrowStudentNumber.count == 8  {
                HStack {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundColor(.ankaraWarning)
                    Text("Öğrenci bulunamadı")
                        .foregroundColor(.ankaraWarning)
                }
                .font(.caption)
            } else if !viewModel.borrowStudentNumber.isEmpty && viewModel.borrowStudentNumber.count < 8 {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundColor(.ankaraLightBlue)
                    Text("Kalan: \(8 - viewModel.borrowStudentNumber.count) hane")
                        .foregroundColor(.ankaraLightBlue)
                }
                .font(.caption)
            }
        }
    }
    
    // MARK: - Book Search Section
    private var bookSearchSection: some View {
        Section(
            header: Text("Kitap Bilgileri"),
            footer: Text("Barkod okutarak veya manuel arama yapabilirsiniz")
        ) {
            // Barkod Girişi
            HStack {
                TextField("Kitap barkodu", text: $viewModel.borrowBookBarcode)
                    .focused($focusedField, equals: .bookBarcode)
                    .keyboardType(.numbersAndPunctuation)
                    .onSubmit {
                        viewModel.searchBookByBarcode()
                    }
                    .onChange(of: viewModel.borrowBookBarcode) { oldValue , newValue in
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            if newValue == viewModel.borrowBookBarcode, newValue.count >= 8 {
                                viewModel.searchBookByBarcode()
                            }
                        }
                    }
                
                Button("Ara") {
                    viewModel.searchBookByBarcode()
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.borrowBookBarcode.isEmpty)
                
                Button(action: { showingBarcodeScanner = true }) {
                    Image(systemName: "barcode.viewfinder")
                }
                .buttonStyle(.bordered)
            }
            
            // Manuel Kitap Arama
            Button(action: { showingBookSearch = true }) {
                HStack {
                    Image(systemName: "book.fill")
                    Text("Kitap Listesinden Seç")
                }
                .font(.subheadline)
                .foregroundColor(.blue)
            }
            
            // Seçilen Kitap Bilgisi
            if let bookTemplate = viewModel.selectedBookTemplate,
               let bookCopy = viewModel.selectedBookCopy {
                BookSelectedView(bookTemplate: bookTemplate, bookCopy: bookCopy)
            } else if !viewModel.borrowBookBarcode.isEmpty {
                HStack {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundColor(.orange)
                    Text("Kitap bulunamadı veya müsait değil")
                        .foregroundColor(.orange)
                }
                .font(.caption)
            }
        }
    }
    
    // MARK: - Selected Items Section
    private var selectedItemsSection: some View {
        Section(header: Text("Ödünç Özeti")) {
            VStack(alignment: .leading, spacing: 12) {
                
                // Öğrenci Özeti
                if let student = viewModel.selectedStudent {
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundColor(.green)
                            .frame(width: 20)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(student.fullName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Text("No: \(student.studentNumber)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                }
                
                // Kitap Özeti
                if let bookTemplate = viewModel.selectedBookTemplate,
                   let bookCopy = viewModel.selectedBookCopy {
                    HStack {
                        Image(systemName: "book.fill")
                            .foregroundColor(.blue)
                            .frame(width: 20)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(bookTemplate.title)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .lineLimit(2)
                            
                            Text("Barkod: \(bookCopy.barcode)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                }
                
                // Ödünç Detayları
                if viewModel.selectedStudent != nil && viewModel.selectedBookTemplate != nil {
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Ödünç Tarihi:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            Text(Date().turkishDateString)
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        
                        HStack {
                            Text("Teslim Tarihi:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            Text(Calendar.current.date(byAdding: .day, value: 14, to: Date())?.turkishDateString ?? "")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        
                        HStack {
                            Text("Ödünç Süresi:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            Text("14 gün")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    // MARK: - Borrowing Rules Section
    private var borrowingRulesSection: some View {
        Section(
            header: Text("Ödünç Kuralları"),
            footer: Text("Bu kurallar sistem ayarlarından değiştirilebilir")
        ) {
            VStack(alignment: .leading, spacing: 8) {
                RuleRowView(
                    icon: "book.fill",
                    title: "Maksimum Kitap",
                    value: "\(BorrowingRule.maxBooksPerStudent) kitap/öğrenci"
                ).padding(.vertical, 2)

                RuleRowView(
                    icon: "calendar",
                    title: "Ödünç Süresi",
                    value: "\(BorrowingRule.defaultBorrowDays) gün"
                ).padding(.vertical, 2)
                
                RuleRowView(
                    icon: "exclamationmark.triangle",
                    title: "Aynı Kitap",
                    value: "Öğrenci aynı kitaptan alamaz"
                ).padding(.vertical, 2)
                
                RuleRowView(
                    icon: "clock",
                    title: "Gecikme",
                    value: "Ceza yok, sadece uyarı"
                ).padding(.vertical, 2)
            }
        }
    }
    
    // MARK: - Validation Section
    private var validationSection: some View {
        Section(
            header: HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                Text("Kontrol Edilmesi Gerekenler")
                    .foregroundColor(.red)
            }
        ) {
            ForEach(validationMessages, id: \.self) { message in
                Label(message, systemImage: "xmark.circle")
                    .foregroundColor(.red)
                    .font(.caption)
            }
        }
    }
    
    // MARK: - Keyboard Toolbar
    private var keyboardToolbar: some View {
        HStack {
            Button("Önceki") {
                if focusedField == .bookBarcode {
                    focusedField = .studentNumber
                }
            }
            .disabled(focusedField == .studentNumber)
            
            Spacer()
            
            Button("Sonraki") {
                if focusedField == .studentNumber {
                    focusedField = .bookBarcode
                }
            }
            .disabled(focusedField == .bookBarcode)
            
            Spacer()
            
            Button("Tamamla") {
                focusedField = nil
            }
        }
    }
    
    // MARK: - Computed Properties
    private var isFormValid: Bool {
        return viewModel.selectedStudent != nil &&
        viewModel.selectedBookCopy != nil &&
        viewModel.selectedBookTemplate != nil
    }
    
    private var validationMessages: [String] {
        var messages: [String] = []
        
        if viewModel.selectedStudent == nil {
            messages.append("Öğrenci seçilmedi")
        }
        
        if viewModel.selectedBookTemplate == nil {
            messages.append("Kitap seçilmedi")
        }
        
        if viewModel.selectedBookCopy == nil {
            messages.append("Müsait kopya bulunamadı")
        }
        
        return messages
    }
    
    // MARK: - Actions
    private func performBorrowOperation() {
        focusedField = nil
        viewModel.borrowBook()
    }
}

// MARK: - Supporting Types
enum BorrowField: Hashable {
    case studentNumber
    case bookBarcode
}

// MARK: - StudentSelectedView
struct StudentSelectedView: View {
    let student: Student
    
    var body: some View {
        HStack {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Text(student.name.prefix(1).uppercased())
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.green)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(student.fullName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text("No: \(student.studentNumber)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("Tel: \(student.phoneNumber)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                
                Text("Seçildi")
                    .font(.caption2)
                    .foregroundColor(.green)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.green.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: - BookSelectedView
struct BookSelectedView: View {
    let bookTemplate: BookTemplate
    let bookCopy: BookCopy
    
    var body: some View {
        HStack {
            Image(systemName: "book.fill")
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 40, height: 40)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(bookTemplate.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(2)
                
                Text("Yazar: \(bookTemplate.author)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("Barkod: \(bookCopy.barcode)")
                    .font(.caption).monospaced()
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.blue)
                
                Text("Müsait")
                    .font(.caption2)
                    .foregroundColor(.blue)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.blue.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: - RuleRowView
struct RuleRowView: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 20)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
        }
    }
}

// MARK: - StudentSearchSheet
struct StudentSearchSheet: View {
    let onStudentSelected: (Student) -> Void
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = StudentListViewModel()
    
    var body: some View {
        NavigationView {
            List {
                ForEach(viewModel.filteredStudents) { student in
                    Button(action: {
                        onStudentSelected(student)
                        dismiss()
                    }) {
                        StudentSearchRowView(student: student)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Öğrenci ara...")
            .navigationTitle("Öğrenci Seç")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            viewModel.loadStudents()
        }
    }
}

// MARK: - StudentSearchRowView
struct StudentSearchRowView: View {
    let student: Student
    
    var body: some View {
        HStack {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Text(student.name.prefix(1).uppercased())
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.green)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(student.fullName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text("No: \(student.studentNumber)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
                .font(.caption)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - BookSearchSheet
struct BookSearchSheet: View {
    let onBookSelected: (BookTemplate) -> Void
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = BookListViewModel()
    
    var body: some View {
        NavigationView {
            List {
                ForEach(viewModel.filteredBooks) { book in
                    Button(action: {
                        onBookSelected(book)
                        dismiss()
                    }) {
                        BookSearchRowView(book: book)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Kitap ara...")
            .navigationTitle("Kitap Seç")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            viewModel.loadBooks()
        }
    }
}

// MARK: - BookSearchRowView
struct BookSearchRowView: View {
    let book: BookTemplate
    
    var body: some View {
        HStack {
            Image(systemName: "book.fill")
                .font(.title3)
                .foregroundColor(.blue)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(book.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(2)
                
                Text("Yazar: \(book.author)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
                .font(.caption)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Preview
struct BorrowBookView_Previews: PreviewProvider {
    static var previews: some View {
        BorrowBookView(viewModel: BorrowingViewModel())
    }
}
