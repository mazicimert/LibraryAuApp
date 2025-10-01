//
//  BookListView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 29.09.2025.
//

import SwiftUI

// MARK: - BookListView
// Ana kitap listesi ekranı
struct BookListView: View {
    
    // MARK: - Properties
    @StateObject private var viewModel = BookListViewModel()
    @EnvironmentObject var networkManager: NetworkManager
    @State private var showingBarcodeScannerSheet = false
    @State private var selectedBookForDetail: BookTemplate?
    
    // MARK: - Body
    var body: some View {
        NavigationView {
            ZStack {
                // Ana içerik
                VStack(spacing: 0) {
                    // Arama ve filtre bölümü
                    searchAndFilterSection
                        .padding(.horizontal)
                        .padding(.top, 8)
                    
                    // İstatistik bilgisi
                    if !viewModel.bookTemplates.isEmpty {
                        statisticsSection
                            .padding(.horizontal)
                    }
                    
                    // Kitap listesi
                    bookListSection
                }
                
                // Loading overlay
                if viewModel.showLoadingIndicator {
                    LoadingOverlayView()
                }
            }
            .navigationTitle("Kitaplar")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    toolbarButtons
                }
            }
            .refreshable {
                viewModel.refreshBooks()
            }
            .sheet(isPresented: $viewModel.showAddBookSheet) {
                AddBookView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingBarcodeScannerSheet) {
                BarcodeScannerSheet { barcode in
                    viewModel.searchByBarcode(barcode)
                }
            }
            .sheet(item: $selectedBookForDetail) { book in
                BookDetailView(bookTemplate: book)
            }
            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(viewModel.alertMessage)
            }
        }
        .onAppear {
            if viewModel.bookTemplates.isEmpty {
                viewModel.loadBooks()
            }
        }
    }
    
    // MARK: - Search and Filter Section
    private var searchAndFilterSection: some View {
        VStack(spacing: 12) {
            // Arama çubuğu
            HStack {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    
                    TextField("Kitap, yazar veya ISBN ara...", text: $viewModel.searchText)
                        .textFieldStyle(PlainTextFieldStyle())
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                
                if !viewModel.searchText.isEmpty {
                    Button(action: viewModel.clearSearch) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                }
            }
            
            // Kategori filtreleri
            if viewModel.categories.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.categories, id: \.self) { category in
                            CategoryFilterChip(
                                category: category,
                                isSelected: viewModel.selectedCategory == category
                            ) {
                                viewModel.selectedCategory = category
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
    
    // MARK: - Statistics Section
    private var statisticsSection: some View {
        HStack {
            Text("\(viewModel.filteredBooks.count) kitap gösteriliyor")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            if !networkManager.isOnline {
                HStack {
                    Image(systemName: "wifi.slash")
                    Text("Çevrimdışı")
                }
                .font(.caption)
                .foregroundColor(.orange)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
    }
    
    // MARK: - Book List Section
    private var bookListSection: some View {
        Group {
            if viewModel.showEmptyState {
                EmptyStateView(
                    icon: "books.vertical",
                    title: "Kitap Bulunamadı",
                    message: viewModel.emptyStateMessage,
                    actionTitle: viewModel.canAddBooks ? "Kitap Ekle" : nil
                ) {
                    viewModel.openAddBookForm()
                }
            } else {
                List {
                    ForEach(viewModel.filteredBooks) { book in
                        BookRowView(
                            book: book,
                            onTap: {
                                selectedBookForDetail = book
                            },
                            onDelete: {
                                viewModel.deleteBook(book)
                            },
                            canDelete: viewModel.canAddBooks
                        )
                    }
                }
                .listStyle(PlainListStyle())
            }
        }
    }
    
    // MARK: - Toolbar Buttons
    private var toolbarButtons: some View {
        HStack(spacing: 16) {
            // Barkod tarama butonu
            Button(action: {
                showingBarcodeScannerSheet = true
            }) {
                Image(systemName: "barcode.viewfinder")
                    .font(.title3)
            }
            .disabled(!networkManager.isOnline)
            
            // Kitap ekleme butonu
            if viewModel.canAddBooks {
                Button(action: viewModel.openAddBookForm) {
                    Image(systemName: "plus")
                        .font(.title3)
                }
            }
        }
    }
}

// MARK: - BookRowView
// Kitap listesi satırı
struct BookRowView: View {
    let book: BookTemplate
    let onTap: () -> Void
    let onDelete: () -> Void
    let canDelete: Bool
    
    var body: some View {
        HStack {
            // Kitap ikonu
            VStack {
                Image(systemName: "book.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                    .frame(width: 40, height: 40)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(8)
                
                Spacer()
            }
            
            // Kitap bilgileri
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.headline)
                    .lineLimit(2)
                
                Text("Yazar: \(book.author)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text("Yayınevi: \(book.publisher)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if !book.category.isEmpty {
                    Text(book.category)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
            
            // Sağ taraf butonları
            VStack {
                Button(action: onTap) {
                    Image(systemName: "info.circle")
                        .font(.title3)
                        .foregroundColor(.blue)
                }
                
                if canDelete {
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .font(.title3)
                            .foregroundColor(.red)
                    }
                    .padding(.top, 8)
                }
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

// MARK: - CategoryFilterChip
// Kategori filtre chip'i
struct CategoryFilterChip: View {
    let category: String
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            Text(category)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color.gray.opacity(0.2))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(16)
        }
    }
}

// MARK: - AddBookView
// Yeni kitap ekleme ekranı
struct AddBookView: View {
    @ObservedObject var viewModel: BookListViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Kitap Bilgileri")) {
                    TextField("Kitap Adı *", text: $viewModel.newBookTitle)
                    TextField("Yazar *", text: $viewModel.newBookAuthor)
                    TextField("ISBN *", text: $viewModel.newBookISBN)
                    TextField("Yayınevi *", text: $viewModel.newBookPublisher)
                    TextField("Editör", text: $viewModel.newBookEditor)
                    TextField("Kategori", text: $viewModel.newBookCategory)
                }
                
                Section(header: Text("Açıklama")) {
                    TextEditor(text: $viewModel.newBookDescription)
                        .frame(minHeight: 100)
                }
                
                if !viewModel.addBookFormErrors.isEmpty {
                    Section(header: Text("Hatalar")) {
                        ForEach(viewModel.addBookFormErrors, id: \.self) { error in
                            Text(error)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    }
                }
            }
            .navigationTitle("Yeni Kitap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kaydet") {
                        viewModel.addNewBook()
                    }
                    .disabled(!viewModel.isAddBookFormValid || viewModel.isAddingBook)
                }
            }
        }
    }
}

// MARK: - BookDetailView
// Kitap detay ekranı (placeholder)
struct BookDetailView: View {
    let bookTemplate: BookTemplate
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Kitap genel bilgileri
                    VStack(alignment: .leading, spacing: 8) {
                        Text(bookTemplate.title)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Yazar: \(bookTemplate.author)")
                            .font(.title3)
                            .foregroundColor(.secondary)
                        
                        Text("Yayınevi: \(bookTemplate.publisher)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        if !bookTemplate.isbn.isEmpty {
                            Text("ISBN: \(bookTemplate.isbn)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Divider()
                    
                    // Açıklama
                    if !bookTemplate.description.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Açıklama")
                                .font(.headline)
                            
                            Text(bookTemplate.description)
                                .font(.body)
                        }
                        
                        Divider()
                    }
                    
                    // Fiziksel kopyalar bölümü
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Fiziksel Kopyalar")
                            .font(.headline)
                        
                        Text("Bu kitabın kopyaları burada listelenecek...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .italic()
                    }
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Kitap Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - BarcodeScannerSheet
// Barkod tarama ekranı (placeholder)
struct BarcodeScannerSheet: View {
    let onBarcodeScanned: (String) -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Image(systemName: "barcode.viewfinder")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                
                Text("Barkod Tarayıcı")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Bu özellik yakında aktif olacak")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                // Demo amaçlı manuel barkod girişi
                VStack(spacing: 16) {
                    Text("Test için barkod giriniz:")
                        .font(.headline)
                    
                    Button("978-605-9129-68-8") {
                        onBarcodeScanned("978-605-9129-68-8")
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    
                    Button("LIB001001") {
                        onBarcodeScanned("LIB001001")
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
                
                Spacer()
            }
            .padding()
            .navigationTitle("Barkod Tara")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview
struct BookListView_Previews: PreviewProvider {
    static var previews: some View {
        BookListView()
            .environmentObject(NetworkManager.shared)
    }
}
