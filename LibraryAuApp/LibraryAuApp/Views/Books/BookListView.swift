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
                    LoadingOverlayView(message: "Yükleniyor...")
                }
            }
            .ankaraBackground()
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
                .foregroundColor(.ankaraWarning)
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
                ScrollView {
                    LazyVStack(spacing: 12) {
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
                            
                            // Ayırıcı çizgi - son kitapta göstermiyoruz...
                            if book.id != viewModel.filteredBooks.last?.id {
                                Divider()
                                    .background(Color.gray.opacity(0.3))
                                    .padding(.horizontal)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }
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
                    .foregroundStyle(Color.ankaraLightBlue)
            }
            .disabled(!networkManager.isOnline)
            
            // Kitap ekleme butonu
            if viewModel.canAddBooks {
                Button(action: viewModel.openAddBookForm) {
                    Image(systemName: "plus")
                        .font(.title3)
                        .foregroundStyle(Color.ankaraLightBlue)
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
        HStack(spacing: 12) {
            // Kitap ikonu - Daha büyük ve modern
            Image(systemName: "book.fill")
                .font(.title)
                .foregroundColor(.white)
                .frame(width: 60, height: 60)
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: [Color.ankaraBlue, Color.ankaraLightBlue]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(12)
                .shadow(color: Color.ankaraBlue.opacity(0.3), radius: 4, x: 0, y: 2)
            
            // Kitap bilgileri
            VStack(alignment: .leading, spacing: 6) {
                Text(book.title)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                HStack(spacing: 4) {
                    Image(systemName: "person.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(book.author)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                HStack(spacing: 4) {
                    Image(systemName: "building.2.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(book.publisher)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                if !book.category.isEmpty {
                    Text(book.category)
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.ankaraLightBlue.opacity(0.15))
                        .foregroundColor(.ankaraLightBlue)
                        .cornerRadius(8)
                }
            }
            
            Spacer()
            
            // Sağ taraf butonları - Daha kompakt
            VStack(spacing: 12) {
                Button(action: onTap) {
                    Image(systemName: "chevron.right")
                        .font(.body)
                        .foregroundColor(.ankaraLightBlue)
                        .frame(width: 32, height: 32)
                        .background(Color.ankaraLightBlue.opacity(0.1))
                        .cornerRadius(8)
                }
                
                if canDelete {
                    Button(action: onDelete) {
                        Image(systemName: "trash.fill")
                            .font(.body)
                            .foregroundColor(.white)
                            .frame(width: 32, height: 32)
                            .background(Color.ankaraDanger)
                            .cornerRadius(8)
                    }
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

// MARK: - CategoryFilterChip
struct CategoryFilterChip: View {
    let category: String
    let isSelected: Bool
    let onTap: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            // Haptic feedback
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
            onTap()
        }) {
            HStack(spacing: 6) {
                // Seçili ise check icon göster
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .transition(.scale.combined(with: .opacity))
                }
                
                Text(category)
                    .font(.system(size: 14, weight: isSelected ? .semibold : .medium))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Group {
                    if isSelected {
                        LinearGradient(
                            gradient: Gradient(colors: [Color.ankaraBlue, Color.ankaraLightBlue]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    } else {
                        Color(.systemGray6)
                    }
                }
            )
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(
                        isSelected ? Color.ankaraBlue.opacity(0.3) : Color.clear,
                        lineWidth: 2
                    )
            )
            .shadow(
                color: isSelected ? Color.ankaraBlue.opacity(0.3) : Color.black.opacity(0.05),
                radius: isSelected ? 6 : 2,
                x: 0,
                y: isSelected ? 3 : 1
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
            .animation(.easeInOut(duration: 0.1), value: isPressed)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    isPressed = true
                }
                .onEnded { _ in
                    isPressed = false
                }
        )
    }
}


// MARK: - Preview
struct BookListView_Previews: PreviewProvider {
    static var previews: some View {
        BookListView()
            .environmentObject(NetworkManager.shared)
    }
}
