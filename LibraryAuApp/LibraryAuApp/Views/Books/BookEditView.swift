//
//  BookEditView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 18.12.2025.
//

import SwiftUI

struct BookEditView: View {
    let book: BookTemplate
    // Güncelleme bitince detaya geri veri yollamak için
    var onUpdate: (BookTemplate) -> Void
    
    @StateObject private var viewModel = BookEditViewModel()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                // Temel Bilgiler
                Section(header: Text("Temel Bilgiler")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .padding(.top, 8)
                ) {
                    TextField("Kitap Adı *", text: $viewModel.title)
                    TextField("Yazar *", text: $viewModel.author)
                    TextField("ISBN *", text: $viewModel.isbn)
                        .keyboardType(.numbersAndPunctuation)
                    TextField("Yayınevi *", text: $viewModel.publisher)
                }
                .listRowBackground(Color(UIColor.systemGray5))
                
                // Detaylar
                Section(header: Text("Detaylar")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .padding(.top, 8)
                ) {
                    TextField("Editör", text: $viewModel.editor)
                    TextField("Kategori", text: $viewModel.category)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Açıklama")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        TextEditor(text: $viewModel.description)
                            .frame(minHeight: 100)
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color(UIColor.systemGray5))
            }
            .scrollContentBackground(.hidden)
            .background(.clear)
            .ankaraBackground() // Sizin custom background modifier'ınız
            .navigationTitle("Kitabı Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                    .foregroundColor(.ankaraLightBlue)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kaydet") {
                        saveChanges()
                    }
                    .fontWeight(.bold)
                    .disabled(!viewModel.isFormValid || viewModel.isLoading)
                    .foregroundColor(viewModel.isFormValid ? .ankaraLightBlue : .gray)
                }
            }
            .overlay(
                Group {
                    if viewModel.isLoading {
                        LoadingOverlayView(message: "Güncelleniyor...")
                    }
                }
            )
            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(viewModel.alertMessage)
            }
        }
        .onAppear {
            // View açıldığında verileri doldur
            viewModel.initialize(with: book)
        }
    }
    
    private func saveChanges() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        
        viewModel.updateBook { updatedBook in
            generator.notificationOccurred(.success)
            if let book = updatedBook {
                onUpdate(book) // Güncel veriyi geri yolla
            }
            dismiss()
        }
    }
}
