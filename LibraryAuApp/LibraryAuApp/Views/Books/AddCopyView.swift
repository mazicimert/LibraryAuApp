//
//  AddCopyView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 7.10.2025.
//

import SwiftUI
import Combine

// MARK: - AddCopyView
// Mevcut kitaba yeni kopya ekleme ekranı
struct AddCopyView: View {
    
    // MARK: - Properties
    let bookTemplate: BookTemplate
    @ObservedObject var viewModel: BookDetailViewModel
    @Environment(\.dismiss) var dismiss
    @StateObject private var addCopyViewModel = AddCopyViewModel()
    
    // MARK: - Body
    var body: some View {
        NavigationView {
            ZStack {
                // Arka plan
                Color.ankaraBlue.opacity(0.3)
                    .ignoresSafeArea()
                
                Form {
                    
                    // Kitap Bilgisi
                    bookInfoSection
                    
                    // Mevcut Kopyalar Özeti
                    existingCopiesSection
                    
                    // Yeni Kopya Ayarları
                    newCopySection
                    
                    // Barkod Önizlemesi
                    barcodePreviewSection
                    
                    // Validasyon
                    if !addCopyViewModel.validationErrors.isEmpty {
                        validationErrorsSection
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(.clear)
            .navigationTitle("Yeni Kopya Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                    .foregroundStyle(Color.ankaraLightBlue)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Ekle") {
                        addCopyViewModel.addCopies(
                            for: bookTemplate,
                            existingCopies: viewModel.bookCopies
                        ) { success in
                            if success {
                                // Başarılı ekleme sonrası ana view'ı yenile
                                viewModel.loadBookCopies(for: bookTemplate.id ?? "")
                                dismiss()
                            }
                        }
                    }
                    .disabled(!addCopyViewModel.isFormValid || addCopyViewModel.isAddingCopies)
                }
            }
            .disabled(addCopyViewModel.isAddingCopies)
            .overlay(
                Group {
                    if addCopyViewModel.isAddingCopies {
                        LoadingOverlay(message: "Kopyalar ekleniyor...")
                    }
                }
            )
            .alert(addCopyViewModel.alertTitle, isPresented: $addCopyViewModel.showAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(addCopyViewModel.alertMessage)
            }
        }
        .onAppear {
            addCopyViewModel.setup(bookTemplate: bookTemplate, existingCopies: viewModel.bookCopies)
        }
    }
    
    // MARK: - Book Info Section
    private var bookInfoSection: some View {
        Section(header: Text("Kitap Bilgisi")
            .font(.subheadline)
            .fontWeight(.semibold)
            .padding(.top , 8)
        ) {
            VStack(alignment: .leading, spacing: 8) {
                Text(bookTemplate.title)
                    .font(.headline)
                    .fontWeight(.bold)
                
                Text("Yazar: \(bookTemplate.author)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if !bookTemplate.isbn.isEmpty {
                    Text("ISBN: \(bookTemplate.isbn)")
                        .font(.caption.monospaced())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            .padding(.vertical, 4)
        }.listRowBackground(Color(UIColor.systemGray5))
        
    }
    
    // MARK: - Existing Copies Section
    private var existingCopiesSection: some View {
        Section(header: Text("Mevcut Durumu")
            .font(.subheadline)
            .fontWeight(.semibold)
            .padding(.top , 8)
        ) {
            HStack(spacing: 30){
                
                // Toplam Kopya
                VStack(spacing: 4) {
                    Text("Toplam Kopya")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                
                    Text("\(viewModel.bookCopies.count)")
                        .font(.title2)
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)

                
                // Müsait
                VStack(spacing: 4) {
                    Text("Müsait")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Text("\(viewModel.availableCopiesCount)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.ankaraSuccess)
                }
                .frame(maxWidth: .infinity)

                
                // Ödünçte
                VStack(spacing: 4) {
                    Text("Ödünçte")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Text("\(viewModel.borrowedCopiesCount)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.ankaraDanger)
                }
                .frame(maxWidth: .infinity)

            }
            .padding(.vertical, 8)
        }.listRowBackground(Color(UIColor.systemGray5))
    }
    
    // MARK: - New Copy Section
    private var newCopySection: some View {
        Section(
            header: Text("Yeni Kopya Ayarları")
                .font(.subheadline)
                .fontWeight(.semibold)
                .padding(.top , 8)
            ,
            footer: Text("En fazla 10 kopya aynı anda ekleyebilirsiniz")
        ) {
            Stepper(
                "Eklenecek Kopya: \(addCopyViewModel.copyCount)",
                value: $addCopyViewModel.copyCount,
                in: 1...10
            )
            .onChange(of: addCopyViewModel.copyCount) {
                addCopyViewModel.updatePreviewBarcodes()
                addCopyViewModel.validateForm()
            }
            
            // Barkod formatı bilgisi
            VStack(alignment: .leading, spacing: 8) {
                Text("Barkod Formatı")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(addCopyViewModel.barcodeFormatDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            }
            .padding(.vertical, 4)
        }.listRowBackground(Color(UIColor.systemGray5))
    }
    
    // MARK: - Barcode Preview Section
    private var barcodePreviewSection: some View {
        Section(header: Text("Oluşturulacak Barkodlar")
            .font(.subheadline)
            .fontWeight(.semibold)
            .padding(.top , 8)
        ) {
            ForEach(addCopyViewModel.previewBarcodes, id: \.barcode) { preview in
                BarcodePreviewRow(
                    barcode: preview.barcode,
                    copyNumber: preview.copyNumber,
                    barcodeType: preview.barcodeType
                )
            }
        }.listRowBackground(Color(UIColor.systemGray5))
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
            ForEach(addCopyViewModel.validationErrors, id: \.self) { error in
                Label(error, systemImage: "xmark.circle")
                    .foregroundColor(.ankaraDanger)
                    .font(.caption)
            }
        }.listRowBackground(Color(UIColor.systemGray5))
    }
}

// MARK: - Supporting Types
struct BarcodePreview {
    let barcode: String
    let copyNumber: Int
    let barcodeType: BarcodeType
}


// MARK: - BarcodePreviewRow
struct BarcodePreviewRow: View {
    let barcode: String
    let copyNumber: Int
    let barcodeType: BarcodeType
    
    var body: some View {
        HStack(spacing: 12) {
            // Barkod tipi ikonu
            Image(systemName: barcodeType == .isbn ? "barcode" : "qrcode")
                .foregroundColor(barcodeType == .isbn ? .ankaraLightBlue : .purple)
                .frame(width: 20)
            
            // Barkod metni
            VStack(alignment: .leading, spacing: 2) {
                Text(barcode)
                    .font(.caption.monospaced())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(4)
                
                Text(barcodeType.description)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Kopya numarası
            Text("Kopya #\(copyNumber)")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - LoadingOverlay
struct LoadingOverlay: View {
    let message: String
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.2)
                
                Text(message)
                    .foregroundColor(.white)
                    .font(.subheadline)
            }
            .padding(24)
            .background(Color.black.opacity(0.7))
            .cornerRadius(12)
        }
    }
}



// MARK: - Preview
struct AddCopyView_Previews: PreviewProvider {
    static var previews: some View {
        AddCopyView(
            bookTemplate: BookTemplate(
                title: "Örnek Kitap",
                author: "Test Yazar",
                isbn: "978-605-9129-68-8",
                publisher: "Test Yayınevi"
            ),
            viewModel: BookDetailViewModel()
        )
    }
}
