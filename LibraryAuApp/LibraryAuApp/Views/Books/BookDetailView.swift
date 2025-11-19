//
//  BookDetailView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 1.10.2025.
//

import SwiftUI

// MARK: - BookDetailView
// Kitap detay ve kopyalar ekranı
struct BookDetailView: View {
    
    // MARK: - Properties
    let bookTemplate: BookTemplate
    @StateObject private var viewModel = BookDetailViewModel()
    @EnvironmentObject var authService: AuthenticationService
    @EnvironmentObject var networkManager: NetworkManager
    @Environment(\.dismiss) var dismiss
    @State private var showAddCopySheet = false
    
    @State private var isDescriptionExpanded: Bool = false
    @State private var isTitleExpanded: Bool = false
    
    // MARK: - Body
    var body: some View {
        NavigationView {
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
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Kapat") {
                        dismiss()
                    }.foregroundStyle(Color.ankaraLightBlue)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if authService.hasPermission(.manageBooks) {
                        Button(action: { showAddCopySheet = true }) {
                            Image(systemName: "plus")
                                .font(.title3)
                                .foregroundStyle(Color.ankaraLightBlue)
                        }
                        .disabled(!networkManager.isOnline)
                    }
                }
            }
            .refreshable {
                viewModel.loadBookCopies(for: bookTemplate.id ?? "")
            }
            .sheet(isPresented: $showAddCopySheet) {
                AddCopyView(bookTemplate: bookTemplate, viewModel: viewModel)
            }
            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(viewModel.alertMessage)
            }
        }
        .onAppear {
            if let bookId = bookTemplate.id {
                viewModel.loadBookCopies(for: bookId)
            }
        }
    }
    
    // MARK: - Book Info Section
    private var bookInfoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Ana bilgiler
            VStack(alignment: .leading, spacing: 8) {
                Text(bookTemplate.title)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .lineLimit(isTitleExpanded ? nil : 3)
                
                if bookTemplate.title.count > 30 {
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
                    .padding(.bottom, 8)
                }
                
                Text("Yazar: \(bookTemplate.author)")
                    .font(.title3)
                    .foregroundColor(.secondary)
                
                Text("Yayınevi: \(bookTemplate.publisher)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if !bookTemplate.editor.isEmpty {
                    Text("Editör: \(bookTemplate.editor)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                if !bookTemplate.isbn.isEmpty {
                    Text("ISBN: \(bookTemplate.isbn)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(6)
                }
            }
            
            // Kategori
            if !bookTemplate.category.isEmpty {
                HStack {
                    Text("Kategori:")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text(bookTemplate.category)
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.ankaraLightBlue.opacity(0.1))
                        .cornerRadius(8)
                        .foregroundColor(.ankaraLightBlue)
                }
            }
            
            // Açıklama
            if !bookTemplate.description.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Açıklama")
                        .font(.headline)
                    
                    // MARK: - Açıklama Metni (Değişiklik burada yapıldı)
                    Text(bookTemplate.description)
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
                    
                    .opacity(bookTemplate.description.count > 150 ? 1 : 0) // Örn. 150 karakterden fazlaysa göster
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
                
                // Durum özeti
                HStack(spacing: 12) {
                    StatusIndicator(
                        color: .ankaraSuccess,
                        count: viewModel.availableCopiesCount,
                        label: "Müsait"
                    )
                    
                    StatusIndicator(
                        color: .ankaraDanger,
                        count: viewModel.borrowedCopiesCount,
                        label: "Ödünçte"
                    )
                }
            }
            
            // Kopyalar listesi
            if viewModel.showLoadingIndicator {
                HStack {
                    Spacer()
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                    Spacer()
                }
                .padding()
            } else if viewModel.bookCopies.isEmpty {
                EmptyStateCopyView {
                    showAddCopySheet = true
                }
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.bookCopies) { copy in
                        BookCopyRowView(
                            copy: copy,
                            onDelete: {
                                viewModel.deleteCopy(copy)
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
struct BookCopyRowView: View {
    let copy: BookCopy
    let onDelete: () -> Void
    let canDelete: Bool
    
    var body: some View {
        HStack {
            // Kopya ikonu ve numarası
            VStack {
                Image(systemName: copy.isAvailable ? "book.fill" : "book")
                    .font(.title2)
                    .foregroundColor(copy.isAvailable ? .ankaraSuccess : .ankaraDanger)
                    .frame(width: 40, height: 40)
                    .background(Color(copy.isAvailable ? Color.ankaraSuccess : Color.ankaraDanger).opacity(0.1))
                    .cornerRadius(8)
                
                Text("#\(copy.copyNumber)")
                    .font(.caption2)
                    .fontWeight(.bold)
            }
            
            // Kopya bilgileri
            VStack(alignment: .leading, spacing: 4) {
                Text(copy.displayBarcode)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(copy.statusText)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.statusColor(for: copy.statusText).opacity(0.2))
                    .cornerRadius(4)
                    .foregroundColor(Color.statusColor(for: copy.statusText))
                
                Text("Ekleme: \(copy.createdAt.dateValue().shortDateString)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Durum ve aksiyonlar
            VStack {
                // Durum ikonu
                Image(systemName: copy.isAvailable ? "checkmark.circle.fill" : "clock.fill")
                    .foregroundColor(copy.isAvailable ? .ankaraSuccess : .ankaraWarning)
                
                // Silme butonu (sadece müsait kopyalar için)
                if canDelete {
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundColor(.ankaraDanger)
                    }
                    .padding(.top, 8)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(UIColor.systemGray5))
        .cornerRadius(10)
        .shadow(radius: 1, y:1)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.ankaraSectionBackground.opacity(0.2), lineWidth: 1)
        )
        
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
