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
    
    // Logo kontrolü
    private var hasLogo: Bool {
        UIImage(named: "ankara_university_logo_black") != nil
    }
    
    // MARK: - Body
    var body: some View {
        NavigationView {
            ZStack {
                // Ana içerik
                VStack(spacing: 0) {
                    
                    // Büyük başlık ve logo bölümü
                    headerSection
                        .padding(.horizontal)
                        .padding(.top, 8)
                    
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
            .navigationBarTitleDisplayMode(.inline)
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
                // Eğer pending delete varsa, onay butonları göster
                if viewModel.pendingDeleteBookId != nil {
                    Button("Sil", role: .destructive) {
                        viewModel.confirmDeleteBookWithAllCopies()
                    }
                    Button("İptal", role: .cancel) {
                        viewModel.cancelDeleteBook()
                    }
                } else {
                    Button("Tamam", role: .cancel) { }
                }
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
    
    // MARK: - Header Section (Büyük başlık + Logo)
    private var headerSection: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Kitaplar")
                .font(.system(size: 34, weight: .bold))
                .foregroundColor(.primary)
            
            Spacer()
            
            // Logo
            if hasLogo {
                Image("ankara_university_logo_black")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 50, height: 50)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
                    .background(Color.clear)

            } else {
                // Fallback icon
                Image(systemName: "building.columns.fill")
                    .font(.title2)
                    .foregroundColor(.ankaraLightBlue)
                    .frame(width: 36, height: 36)
            }
            
        }
        .padding(.trailing, 12)
        .padding(.bottom, 4)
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
                            
                            // YENİ YAPI ENTEGRASYONU
                            SwipeableRow(content: {
                                // Mevcut görünüm
                                BookRowView(book: book)
                                    .onTapGesture {
                                        selectedBookForDetail = book
                                    }
                            }, onDelete: {
                                viewModel.deleteBookWithAllCopies(book)
                            })
                            .padding(.horizontal) // Listenin kenar boşlukları
                            
                            // Ayırıcı çizgi yerine artık kart yapısı kullandığımız için
                            // spacing yeterli olacaktır, divider'a gerek kalmayabilir.
                        }
                    }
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
// Kitap listesi satırı (Görsel olarak güncellenmiş hali)
struct BookRowView: View {
    let book: BookTemplate
    // onDelete closure'ını buradan kaldırdık çünkü SwipeableRow yönetecek
    // ama görsel düzen için tutabiliriz, sadece buton olarak kullanmayacağız.
    
    var body: some View {
        HStack(spacing: 12) {
            // ... (Sol taraf aynı kalacak) ...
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
            
            // Kitap bilgileri (Aynı)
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
                
                // ... Diğer text alanları aynı ...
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
            
            // SAĞ TARAF GÜNCELLEMESİ:
            // Sadece detay ikonu kaldı, silme butonu swipe ile gelecek.
            Image(systemName: "chevron.right")
                .font(.body)
                .foregroundColor(.ankaraLightBlue)
                .frame(width: 32, height: 32)
                .background(Color.ankaraLightBlue.opacity(0.1))
                .cornerRadius(8)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
     
        .background(.thinMaterial)
    }
}

// MARK: - SwipeableRow (Custom Swipe Action)
struct SwipeableRow<Content: View>: View {
    let content: Content
    let onDelete: () -> Void
    
    // Gesture State
    @State private var offset: CGFloat = 0
    
    // Sabitler
    private let deleteButtonWidth: CGFloat = 100
    
    init(@ViewBuilder content: () -> Content, onDelete: @escaping () -> Void) {
        self.content = content()
        self.onDelete = onDelete
    }
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            // Matematiksel hata düzeltmesi (önceki adımımız)
            let swipePercentage = width > 0 ? -offset / width : 0
            
            ZStack(alignment: .trailing) {
                // 1. KATMAN: Arka Plan (Kırmızı Alan)
                if offset < 0 {
                    ZStack(alignment: .trailing) {
                        Color.red
                            .cornerRadius(16)
                        
                        HStack(spacing: 4) {
                            Image(systemName: "trash.fill")
                            Text("Sil")
                                .fontWeight(.bold)
                        }
                        .foregroundColor(.white)
                        .padding(.trailing, 30)
                        .offset(x: swipePercentage > 0.8 ? -width * 0.5 : 0)
                        .animation(.easeInOut(duration: 0.2), value: swipePercentage > 0.8)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        
                        onDelete()
                        
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            offset = 0
                        }
                    }
                }
                
                // 2. KATMAN: Ön Yüz
                content
                    .background(.thinMaterial)
                    .cornerRadius(16)
                    .offset(x: offset)
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 20, coordinateSpace: .local)
                            .onChanged { value in
                                if abs(value.translation.height) > abs(value.translation.width) {
                                    return
                                }
                                
                                if value.translation.width < 0 {
                                    self.offset = value.translation.width
                                } else if offset < 0 {
                                    self.offset = min(0, value.translation.width - deleteButtonWidth)
                                }
                            }
                            .onEnded { value in
                                let finalPercentage = width > 0 ? -offset / width : 0
                                
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    if finalPercentage < 0.2 {
                                        // %20'den azsa kapat
                                        offset = 0
                                    }
                                    else if finalPercentage >= 0.2 && finalPercentage < 0.8 {
                                        // Aradaysa butonu açık tut
                                        offset = -deleteButtonWidth
                                    }
                                    else {
                                        // %80'den fazlaysa:
                                        // 1. Önce silme işlemini (Alert'i) tetikle
                                        onDelete()
                                        // 2. Satırı hemen eski haline (kapalı) getir.
                                        offset = 0
                                    }
                                }
                            }
                    )
            }
        }
        .frame(height: 100)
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
