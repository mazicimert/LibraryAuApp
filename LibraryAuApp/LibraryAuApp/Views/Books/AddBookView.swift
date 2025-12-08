//
//  AddBookView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 3.10.2025.
//

import SwiftUI

// MARK: - AddBookView
// Yeni kitap ekleme ekranı
struct AddBookView: View {
    
    // MARK: - Properties
    @ObservedObject var viewModel: BookListViewModel
    @Environment(\.dismiss) var dismiss
    @State private var initialCopyCount = 1
    @State private var showAdvancedOptions = false
    @State private var showBarcodeScanner = false

    
    // MARK: - Body
    var body: some View {
        NavigationView {
            
            Form {
                
                // Temel Bilgiler
                basicInfoSection
                
                // Gelişmiş Seçenekler
                advancedOptionsSection
                
                // İlk Kopya Ayarları
                initialCopySection
                
                // Validasyon Hataları
                if !viewModel.addBookFormErrors.isEmpty {
                    validationErrorsSection
                }
                
                // Önizleme
                previewSection
            }
            .scrollContentBackground(.hidden)
            .background(.clear)
            .ankaraBackground()
            .navigationTitle("Yeni Kitap Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }.foregroundStyle(Color.ankaraLightBlue)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kaydet") {
                        addBookWithCopies()
                    }
                    .disabled(!isFormValid || viewModel.isAddingBook)
                    .foregroundStyle(isFormValid ? Color.ankaraLightBlue : Color.gray)
                    
                }
            }
            .disabled(viewModel.isAddingBook)
            .overlay(
                Group {
                    if viewModel.isAddingBook {
                        Color.black.opacity(0.3)
                            .ignoresSafeArea()
                            .overlay(
                                VStack(spacing: 16) {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(1.2)
                                    
                                    Text("Kitap ekleniyor...")
                                        .foregroundColor(.white)
                                        .font(.subheadline)
                                }
                                    .padding(24)
                                    .background(Color.black.opacity(0.7))
                                    .cornerRadius(12)
                            )
                    }
                }
            )
            .sheet(isPresented: $showBarcodeScanner) {
                BarcodeScannerView { barcode in
                    // ISBN'i kaydet
                    viewModel.newBookISBN = barcode 
                    showBarcodeScanner = false
                    
                    // Haptic feedback
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.success)
                    
                    // Otomatik kitap bilgisi çek
                    viewModel.fetchBookInfoFromISBN(barcode)
                }
            }
            .alert(viewModel.addBookAlertTitle, isPresented: $viewModel.showAddBookAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(viewModel.addBookAlertMessage)
            }
        }
    }
    
    // MARK: - Basic Info Section
    private var basicInfoSection: some View {
        Section(header: Text("Temel Bilgiler")
            .font(.subheadline)
            .fontWeight(.semibold)
            .padding(.top , 8)
                
        ) {
            // TITLE
            TextField("Kitap Adı *", text: $viewModel.newBookTitle)
                .autocapitalization(.words)
            
            // AUTHOR
            TextField("Yazar *", text: $viewModel.newBookAuthor)
                .autocapitalization(.words)
            
            // ISBN
            VStack(spacing: 8) {
                HStack {
                    TextField("ISBN *", text: $viewModel.newBookISBN)
                        .keyboardType(.numbersAndPunctuation)
                        .disabled(viewModel.isFetchingBookInfo) // Bilgi çekilirken devre dışı
                        .onChange(of: viewModel.newBookISBN) { newValue,oldValue in
                            // Debounce ile sadece kullanıcı yazmayı bitirdiğinde çek
                            let cleanISBN = newValue.replacingOccurrences(of: "-", with: "")
                            if cleanISBN.count == 13 || cleanISBN.count == 10 {
                                // 1 saniye bekle, sonra çek
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                                    if viewModel.newBookISBN == newValue &&
                                        viewModel.newBookTitle.isEmpty {
                                        viewModel.fetchBookInfoFromISBN(newValue)
                                    }
                                }
                            }
                        }
                    
                    // Barkod tarama butonu
                    Button(action: {
                        showBarcodeScanner = true
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "barcode.viewfinder")
                            Text("Tara")
                                .font(.caption)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.ankaraLightBlue)
                        .cornerRadius(8)
                    }
                    .disabled(viewModel.isFetchingBookInfo)
                }
                
                // Loading indicator
                if viewModel.isFetchingBookInfo {
                    HStack {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Kitap bilgileri çekiliyor...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                // ISBN formatı göster
                else if !viewModel.newBookISBN.isEmpty && BarcodeGenerator.isValidBarcode(viewModel.newBookISBN) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                        Text("Geçerli ISBN formatı")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            
            // PUBLISHER
            TextField("Yayınevi *", text: $viewModel.newBookPublisher)
                .autocapitalization(.words)
        }
        .listRowBackground(Color(UIColor.systemGray5))
        
    }
    
    // MARK: - Advanced Options Section
    private var advancedOptionsSection: some View {
        Section(
            header: HStack {
                Text("Gelişmiş Seçenekler")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .padding(.top , 8)
                
                Spacer()
                Button(showAdvancedOptions ? "Gizle" : "Göster") {
                    withAnimation {
                        showAdvancedOptions.toggle()
                    }
                }
                .font(.caption)
                .foregroundColor(.ankaraLightBlue)
            }
        ) {
            if showAdvancedOptions {
                TextField("Editör", text: $viewModel.newBookEditor)
                    .autocapitalization(.words)
                
                TextField("Kategori", text: $viewModel.newBookCategory)
                    .autocapitalization(.words)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Açıklama")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    TextEditor(text: $viewModel.newBookDescription)
                        .frame(minHeight: 100)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                }
            }
        }
    }
    
    // MARK: - Initial Copy Section
    private var initialCopySection: some View {
        Section(
            header: Text("İlk Kopya Ayarları")
                .font(.subheadline)
                .fontWeight(.semibold)
                .padding(.top , 8)
            
            ,
            footer: Text("Kitap eklendikten sonra daha fazla kopya ekleyebilirsiniz")
        ) {
            Stepper(
                "Kopya Sayısı: \(initialCopyCount)",
                value: $initialCopyCount,
                in: 1...10
            ).listRowBackground(Color(UIColor.systemGray5))
            
            
            
            // Barkod önizlemesi
            VStack(alignment: .leading, spacing: 8) {
                Text("Oluşturulacak Barkodlar:")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if !viewModel.newBookISBN.isEmpty {
                    ForEach(1...initialCopyCount, id: \.self) { copyNumber in
                        let barcode = generatePreviewBarcode(copyNumber: copyNumber)
                        HStack {
                            Image(systemName: "barcode")
                                .foregroundColor(.ankaraLightBlue)
                            
                            Text(barcode)
                                .font(.caption.monospaced())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(4)
                            
                            Spacer()
                            
                            Text("Kopya \(copyNumber)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                } else {
                    Text("ISBN girilince barkod önizlemesi gösterilecek")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .italic()
                }
            }.listRowBackground(Color(UIColor.systemGray5))
            
        }
    }
    
    // MARK: - Validation Errors Section
    private var validationErrorsSection: some View {
        Section(
            header: HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.ankaraDanger)
                Text("Hatalar")
                    .foregroundColor(.ankaraDanger)
            }
        ) {
            ForEach(viewModel.addBookFormErrors, id: \.self) { error in
                Label(error, systemImage: "xmark.circle")
                    .foregroundColor(.ankaraDanger)
                    .font(.caption)
            }.listRowBackground(Color(UIColor.systemGray5))
        }
    }
    

    // MARK: - Preview Section
    private var previewSection: some View {
        Section(header: Text("Önizleme")
            .font(.subheadline)
            .fontWeight(.semibold)
            .padding(.top , 8)
        ) {
            VStack(alignment: .leading, spacing: 8) {
                if !viewModel.newBookTitle.isEmpty {
                    Text(viewModel.newBookTitle)
                        .font(.headline)
                        .fontWeight(.bold)
                } else {
                    Text("Kitap Adı")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .italic()
                }
                
                if !viewModel.newBookAuthor.isEmpty {
                    Text("Yazar: \(viewModel.newBookAuthor)")
                        .font(.subheadline)
                } else {
                    Text("Yazar: -")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .italic()
                }
                
                if !viewModel.newBookPublisher.isEmpty {
                    Text("Yayınevi: \(viewModel.newBookPublisher)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if !viewModel.newBookCategory.isEmpty {
                    Text(viewModel.newBookCategory)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                        .foregroundColor(.ankaraLightBlue)
                }
                
                Divider()
                
                HStack {
                    Text("Toplam \(initialCopyCount) kopya oluşturulacak")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    if isFormValid {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundColor(.ankaraDanger)
                    }
                }
            }
            .padding(.vertical, 8)
        }.listRowBackground(Color(UIColor.systemGray5))
    }
    
    // MARK: - Computed Properties
    private var isFormValid: Bool {
        return viewModel.isAddBookFormValid && initialCopyCount > 0
    }
    
    // MARK: - Methods
    
    /// Önizleme için barkod oluştur
    private func generatePreviewBarcode(copyNumber: Int) -> String {
        let isbn = viewModel.newBookISBN.trimmed
        
        if initialCopyCount == 1 {
            return isbn
        } else {
            
            let bookId = viewModel.nextBookId
            return "LIB\(String(format: "%03d", bookId))\(String(format: "%03d", copyNumber))"
        }
    }
    
    /// Kitap ve kopyaları ekle
    private func addBookWithCopies() {
        viewModel.addNewBookWithCopies(copyCount: initialCopyCount) {
            dismiss()
        }
    }
}


// MARK: - Preview
struct AddBookView_Previews: PreviewProvider {
    static var previews: some View {
        AddBookView(viewModel: BookListViewModel())
    }
}


