//
//  BookDetailView.swift (Alternative Version)
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 1.10.2025.
//

import SwiftUI

// MARK: - BookDetailView
// Kitap detay ve kopyalar ekranı
struct BookDetailView: View {
    
    // MARK: - Properties
    let initialBookTemplate: BookTemplate
    
    @State private var currentBook: BookTemplate

    @StateObject private var viewModel = BookDetailViewModel()
    @EnvironmentObject var authService: AuthenticationService
    @EnvironmentObject var networkManager: NetworkManager
    
    @State private var showAddCopySheet = false
    @State private var showEditSheet = false
    
    @State private var isDescriptionExpanded: Bool = false
    @State private var isTitleExpanded: Bool = false
    
    @State private var showDeleteConfirmation = false
    @State private var copyToDelete: BookCopy?
    
    init(bookTemplate: BookTemplate) {
        self.initialBookTemplate = bookTemplate
        _currentBook = State(initialValue: bookTemplate)
    }
    
    // MARK: - Body
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 20) {
                    // Kitap Genel Bilgileri
                    bookInfoSection
                    
                    Divider()
                }
                .padding([.horizontal, .top])
                
                VStack(alignment: .leading, spacing: 16) {
                    bookCopiesSection
                    
                    Spacer(minLength: 20)
                }
                .padding([.horizontal, .bottom])
            }
        }
        .ankaraBackground()
        .navigationTitle("Kitap Detayı")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack {
                    if authService.hasPermission(.manageBooks) {
                        
                        Button(action: { showEditSheet = true }) {
                            Image(systemName: "pencil.circle")
                                .font(.title3)
                                .foregroundStyle(Color.ankaraLightBlue)
                        }
                        .disabled(!networkManager.isOnline)
                        
                        Button(action: { showAddCopySheet = true }) {
                            Image(systemName: "plus")
                                .font(.title3)
                                .foregroundStyle(Color.ankaraLightBlue)
                        }
                        .disabled(!networkManager.isOnline)
                    }
                }
            }
        }
        .refreshable {
            viewModel.loadBookCopies(for: currentBook.id ?? "")
        }
        .sheet(isPresented: $showEditSheet) {
            BookEditView(book: currentBook) { updatedBook in
                self.currentBook = updatedBook
            }
        }
        .sheet(isPresented: $showAddCopySheet) {
            AddCopyView(bookTemplate: currentBook, viewModel: viewModel)
        }
        .alert("Kopyayı Sil", isPresented: $showDeleteConfirmation) {
            Button("Sil", role: .destructive) {
                if let copy = copyToDelete {
                    viewModel.deleteCopy(copy)
                    copyToDelete = nil
                }
            }
            Button("İptal", role: .cancel) {
                copyToDelete = nil
            }
        } message: {
            if let copy = copyToDelete {
                Text("'\(currentBook.title)' kitabının #\(copy.copyNumber) numaralı kopyasını silmek istediğinizden emin misiniz?\n\nBarkod: \(copy.displayBarcode)\n\nBu işlem geri alınamaz.")
            }
        }
        
        
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(viewModel.alertMessage)
        }
        .onAppear {
            if let bookId = currentBook.id {
                viewModel.loadBookCopies(for: bookId)
            }
        }
    }
    
    // MARK: - Book Info Section
    private var bookInfoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Ana bilgiler
            VStack(alignment: .leading, spacing: 12) {
                // Kitap başlığı - daha küçük ve compact
                Text(currentBook.title)
                    .font(.title2)
                    .fontWeight(.bold)
                    .lineLimit(isTitleExpanded ? nil : 2)
                
                if currentBook.title.count > 40 {
                    Button(action: {
                        withAnimation(.easeInOut) {
                            isTitleExpanded.toggle()
                        }
                    }) {
                        Text(isTitleExpanded ? "Daha Az Göster" : "Devamını Gör")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.ankaraLightBlue)
                    }
                }
                
                Divider()
                    .padding(.vertical, 4)
                
                Text("Yazar: \(currentBook.author)")
                    .font(.body)
                    .foregroundColor(.primary)
                
                Text("Yayınevi: \(currentBook.publisher)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if !currentBook.editor.isEmpty {
                    Text("Editör: \(currentBook.editor)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                if !currentBook.isbn.isEmpty {
                    Text("ISBN: \(currentBook.isbn)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(6)
                }
            }
            
            // Kategori
            if !currentBook.category.isEmpty {
                HStack {
                    Text("Kategori:")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text(currentBook.category)
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.ankaraLightBlue.opacity(0.1))
                        .cornerRadius(8)
                        .foregroundColor(.ankaraLightBlue)
                }
            }
            
            // Açıklama
            if !currentBook.description.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Açıklama")
                        .font(.headline)
                    
                    // MARK: - Açıklama Metni (Değişiklik burada yapıldı)
                    Text(currentBook.description)
                        .font(.body)
                    // Metin genişletilmediyse, 5 satır ile sınırla.
                        .lineLimit(isDescriptionExpanded ? nil : 5)
                    
                    // "Devamını Gör" / "Daha Az Göster" Butonu
                    Button(action: {
                        withAnimation(.easeInOut) {
                            isDescriptionExpanded.toggle()
                        }
                    }) {
                        Text(isDescriptionExpanded ? "Daha Az Göster" : "Devamını Gör")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.ankaraLightBlue)
                    }
                    
                    .opacity(currentBook.description.count > 150 ? 1 : 0) // Örn. 150 karakterden fazlaysa göster
                }
                .onTapGesture {
                    // Metne tıklayarak genişletme
                    withAnimation(.easeInOut) {
                        isDescriptionExpanded.toggle()
                    }
                }
            }
        }
    }
    
    // MARK: - Book Copies Section
    private var bookCopiesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Başlık ve istatistik
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Fiziksel Kopyalar")
                        .font(.headline)
                    
                    Text("\(viewModel.bookCopies.count) kopya • \(viewModel.availableCopiesCount) müsait")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Durum göstergeleri
                HStack(spacing: 16) {
                    StatusIndicator(
                        color: .ankaraSuccess,
                        count: viewModel.availableCopiesCount,
                        label: "Müsait"
                    )
                    
                    StatusIndicator(
                        color: .red,
                        count: viewModel.borrowedCopiesCount,
                        label: "Ödünçte"
                    )
                }
            }
            
            // Kopya listesi veya boş durum
            if viewModel.bookCopies.isEmpty {
                if authService.hasPermission(.manageBooks) {
                    EmptyStateCopyView(onAddCopy: { showAddCopySheet = true })
                } else {
                    Text("Bu kitabın henüz fiziksel kopyası bulunmuyor")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding()
                }
            } else {
                VStack(spacing: 12) {
                    ForEach(viewModel.bookCopies) { copy in
                        BookCopyRowView(
                            copy: copy,
                            onDelete: {
                                copyToDelete = copy
                                showDeleteConfirmation = true
                            },
                            canDelete: authService.hasPermission(.manageBooks) && copy.isAvailable
                        )
                    }
                }
            }
        }
    }
}
// MARK: - BookCopyRowView
// Modern ve diğer row tasarımlarıyla tutarlı
struct BookCopyRowView: View {
    let copy: BookCopy
    let onDelete: () -> Void
    let canDelete: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Sol taraf: Kitap ikonu - BookRowView ile aynı stil
            Image(systemName: copy.isAvailable ? "book.fill" : "book.closed.fill")
                .font(.title)
                .foregroundColor(.white)
                .frame(width: 60, height: 60)
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            copy.isAvailable ? Color.ankaraBlue : Color.ankaraBlue,
                            copy.isAvailable ? Color.ankaraLightBlue : Color.ankaraLightBlue
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(12)
                .shadow(
                    color: (copy.isAvailable ? Color.ankaraBlue : Color.red).opacity(0.3),
                    radius: 4,
                    x: 0,
                    y: 2
                )
            
            // Orta: Bilgiler
            VStack(alignment: .leading, spacing: 6) {
                // Kopya numarası
                Text("Kopya #\(copy.copyNumber)")
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)
                    .foregroundColor(.primary)
                
                // Barkod bilgisi
                HStack(spacing: 4) {
                    Image(systemName: "barcode.viewfinder")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(copy.displayBarcode)
                        .font(.subheadline)
                        .monospaced()
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                // Ekleme tarihi
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(copy.createdAt.dateValue().shortDateString)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                // Durum rozeti
                Text(copy.statusText)
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusBackgroundColor)
                    .foregroundColor(statusForegroundColor)
                    .cornerRadius(8)
            }
            
            Spacer()
            
            // Sağ taraf: Durum ve silme butonu
            VStack(spacing: 12) {
                // Durum ikonu
                Image(systemName: copy.isAvailable ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.body)
                    .foregroundColor(copy.isAvailable ? Color.ankaraSuccess : Color.red)
                    .frame(width: 32, height: 32)
                    .background(
                        (copy.isAvailable ? Color.ankaraSuccess : Color.red).opacity(0.1)
                    )
                    .cornerRadius(8)
                
                // Silme butonu (sadece müsait kopyalar için)
                if canDelete {
                    Button(action: {}) {
                        Image(systemName: "trash.fill")
                            .font(.body)
                            .foregroundColor(.white)
                            .frame(width: 32, height: 32)
                            .background(Color.ankaraDanger)
                            .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .highPriorityGesture(
                        TapGesture().onEnded { _ in
                            onDelete()
                        }
                    )
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(.thinMaterial)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(borderColorForCopy, lineWidth: 2)
        )
    }
    
    // MARK: - Computed Properties
    
    private var statusBackgroundColor: Color {
        copy.isAvailable ? Color.ankaraLightBlue.opacity(0.15) : Color.red.opacity(0.15)
    }
    
    private var statusForegroundColor: Color {
        copy.isAvailable ? Color.ankaraLightBlue : Color.red
    }
    
    private var borderColorForCopy: Color {
        copy.isAvailable ? Color.gray.opacity(0.2) : Color.red.opacity(0.3)
    }
}

// MARK: - StatusIndicator
struct StatusIndicator: View {
    let color: Color
    let count: Int
    let label: String
    
    var body: some View {
        VStack(spacing: 2) {
            Text("\(count)")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - EmptyStateCopyView
struct EmptyStateCopyView: View {
    let onAddCopy: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "books.vertical")
                .font(.system(size: 40))
                .foregroundColor(.gray)
            
            Text("Henüz fiziksel kopya yok")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text("Bu kitabın fiziksel kopyalarını ekleyerek ödünç vermeye başlayabilirsiniz")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            Button(action: onAddCopy) {
                Text("İlk Kopyayı Ekle")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.ankaraLightBlue)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .background(Color.ankaraLightBlue.opacity(0.1))
                    .cornerRadius(8)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}



// MARK: - Preview
struct BookDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            BookDetailView(
                bookTemplate: BookTemplate(
                    title: "Örnek Kitap",
                    author: "Test Yazar",
                    isbn: "123456789",
                    publisher: "Test Yayınevi"
                )
            )
            .environmentObject(AuthenticationService.shared)
            .environmentObject(NetworkManager.shared)
        }
    }
}
