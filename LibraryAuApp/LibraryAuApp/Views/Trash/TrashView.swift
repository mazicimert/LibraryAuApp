import SwiftUI

struct TrashView: View {
    @StateObject private var viewModel = TrashViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var selectedTab = 0
    
    // Alert State'leri
    @State private var showDeleteAlert = false
    @State private var itemToDelete: Any? = nil
    @State private var deleteAction: (() -> Void)? = nil
    
    @State private var showRestoreAlert = false
    @State private var itemToRestore: Any? = nil
    @State private var restoreAction: (() -> Void)? = nil
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Segmented Control
                Picker("Kategori", selection: $selectedTab) {
                    Text("Kitaplar").tag(0)
                    Text("Öğrenciler").tag(1)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()
                .background(Color(.systemGroupedBackground))
                
                if viewModel.isLoading {
                    Spacer()
                    ProgressView("Yükleniyor...")
                    Spacer()
                } else if let error = viewModel.errorMessage {
                    errorView(message: error)
                } else {
                    TabView(selection: $selectedTab) {
                        booksList.tag(0)
                        studentsList.tag(1)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            .navigationTitle("Çöp Kutusu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") { dismiss() }
                }
            }
            .onAppear { viewModel.fetchAllTrash() }
            .alert("Kalıcı Olarak Sil", isPresented: $showDeleteAlert) {
                Button("İptal", role: .cancel) { cleanupAlerts() }
                Button("Sil", role: .destructive) { deleteAction?() }
            } message: {
                deleteMessage
            }
            .alert("Geri Yükle", isPresented: $showRestoreAlert) {
                Button("İptal", role: .cancel) { cleanupAlerts() }
                Button("Geri Yükle") { restoreAction?() }
            } message: {
                restoreMessage
            }
        }
    }
    
    // MARK: - Subviews
    
    private var booksList: some View {
        List {
            if viewModel.deletedBooks.isEmpty {
                emptyStateView(icon: "books.vertical", text: "Silinmiş kitap yok")
            } else {
                ForEach(viewModel.deletedBooks) { item in
                    HStack(spacing: 12) {
                        // Kitap İkonu
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.orange.opacity(0.1))
                                .frame(width: 40, height: 40)
                            Image(systemName: "book.closed.fill")
                                .foregroundColor(.orange)
                        }
                        
                        // Bilgiler
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.book.title)
                                    .fontWeight(.semibold)
                                    .lineLimit(1)
                                
                                // Kopya Sayısı Rozeti
                                if item.copyCount > 0 {
                                    HStack(spacing: 2) {
                                        Image(systemName: "doc.on.doc")
                                            .font(.caption2)
                                        Text("\(item.copyCount)")
                                            .font(.caption2)
                                            .fontWeight(.bold)
                                    }
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.1))
                                    .foregroundColor(.blue)
                                    .clipShape(Capsule())
                                }
                            }
                            
                            Text(item.book.author)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            if let deletedDate = item.book.deletedAt?.dateValue() {
                                Text("Silindi: \(deletedDate.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption2)
                                    .foregroundColor(.red.opacity(0.8))
                            }
                        }
                        
                        Spacer()
                        
                        // Butonlar
                        actionButtons(for: item)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .listStyle(.plain)
    }
    
    private var studentsList: some View {
        List {
            if viewModel.deletedStudents.isEmpty {
                emptyStateView(icon: "person.slash", text: "Silinmiş öğrenci yok")
            } else {
                ForEach(viewModel.deletedStudents) { student in
                    HStack(spacing: 12) {
                        // Öğrenci İkonu
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.blue.opacity(0.1))
                                .frame(width: 40, height: 40)
                            Image(systemName: "person.fill")
                                .foregroundColor(.blue)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(student.fullName)
                                .fontWeight(.semibold)
                            
                            Text(student.studentNumber)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            if let deletedDate = student.deletedAt?.dateValue() {
                                Text("Silindi: \(deletedDate.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption2)
                                    .foregroundColor(.red.opacity(0.8))
                            }
                        }
                        
                        Spacer()
                        
                        actionButtons(for: student)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .listStyle(.plain)
    }
    
    // MARK: - Helper Views & Methods
    
    private func actionButtons(for item: Any) -> some View {
        HStack(spacing: 0) {
            Button {
                prepareRestore(item)
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .foregroundColor(.green)
                    .frame(width: 32, height: 32)
                    .background(Color.green.opacity(0.1))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 8)
            
            Button {
                prepareDelete(item)
            } label: {
                Image(systemName: "trash")
                    .foregroundColor(.red)
                    .frame(width: 32, height: 32)
                    .background(Color.red.opacity(0.1))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }
    
    private func emptyStateView(icon: String, text: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundColor(.gray.opacity(0.5))
            Text(text)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .listRowSeparator(.hidden)
        .padding(.top, 40)
    }
    
    private func errorView(message: String) -> some View {
        VStack {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundColor(.orange)
            Text("Hata: \(message)")
                .multilineTextAlignment(.center)
                .padding()
        }
    }
    
    // MARK: - Logic Helpers
    
    private func prepareRestore(_ item: Any) {
        if let bookItem = item as? TrashBookItem {
            itemToRestore = bookItem
            restoreAction = { viewModel.restoreBook(bookItem) }
            showRestoreAlert = true
        } else if let student = item as? Student {
            itemToRestore = student
            restoreAction = { viewModel.restoreStudent(student) }
            showRestoreAlert = true
        }
    }
    
    private func prepareDelete(_ item: Any) {
        if let bookItem = item as? TrashBookItem {
            itemToDelete = bookItem
            deleteAction = { viewModel.deleteBookPermanently(bookItem) }
            showDeleteAlert = true
        } else if let student = item as? Student {
            itemToDelete = student
            deleteAction = { viewModel.deleteStudentPermanently(student) }
            showDeleteAlert = true
        }
    }
    
    private func cleanupAlerts() {
        itemToDelete = nil
        deleteAction = nil
        itemToRestore = nil
        restoreAction = nil
    }
    
    private var restoreMessage: Text {
        if let item = itemToRestore as? TrashBookItem {
            // BURADA SAYIYI KULLANIYORUZ
            let count = item.copyCount
            let suffix = count > 0 ? " ve \(count) adet kopyası" : ""
            return Text("'\(item.book.title)' kitabı\(suffix) kütüphaneye geri eklenecek. Onaylıyor musunuz?")
        } else if let student = itemToRestore as? Student {
            return Text("'\(student.fullName)' öğrencisi sisteme geri eklenecek. Onaylıyor musunuz?")
        }
        return Text("Geri yüklemek istediğinize emin misiniz?")
    }
    
    private var deleteMessage: Text {
        if let item = itemToDelete as? TrashBookItem {
            let count = item.copyCount
            let suffix = count > 0 ? " ve \(count) adet kopyası" : ""
            return Text("'\(item.book.title)' kitabı\(suffix) KALICI OLARAK silinecek. Bu işlem geri alınamaz!")
        } else if let student = itemToDelete as? Student {
            return Text("'\(student.fullName)' öğrencisi kalıcı olarak silinecek. Bu işlem geri alınamaz!")
        }
        return Text("Kalıcı olarak silmek istediğinize emin misiniz?")
    }
}
