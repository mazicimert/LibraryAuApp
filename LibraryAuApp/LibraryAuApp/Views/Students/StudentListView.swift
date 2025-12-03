//
//  StudentListView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 7.10.2025.
//

import SwiftUI

// MARK: - StudentListView
// Öğrenci listesi ana ekranı
struct StudentListView: View {
    
    // MARK: - Properties
    @StateObject private var viewModel = StudentListViewModel()
    @EnvironmentObject var networkManager: NetworkManager
    @State private var showingExportSheet = false
    
    @State private var showingDeleteConfirmation = false
    @State private var studentToDelete: Student?
    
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
                    
                    // Arama bölümü
                    searchSection
                        .padding(.horizontal)
                        .padding(.top, 8)
                    
                    // İstatistik bilgisi
                    if !viewModel.students.isEmpty {
                        statisticsSection
                            .padding(.horizontal)
                    }
                    
                    // Öğrenci listesi
                    studentListSection
                }
                
                // Loading overlay
                if viewModel.showLoadingIndicator {
                    LoadingOverlayView(message: "Yükleniyor...")
                }
            }
            .ankaraBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    // Export butonu
                    if !viewModel.students.isEmpty {
                        Button(action: { showingExportSheet = true }) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.title3)
                                .foregroundStyle(Color.ankaraLightBlue)
                            
                        }
                    }
                    
                    // Öğrenci ekleme butonu
                    if viewModel.canAddStudents {
                        Button(action: viewModel.openAddStudentForm) {
                            Image(systemName: "plus")
                                .font(.title3)
                                .foregroundStyle(Color.ankaraLightBlue)
                        }
                    }
                }
            }
            .refreshable {
                viewModel.refreshStudents()
            }
            .sheet(isPresented: $viewModel.showAddStudentSheet) {
                AddStudentView(viewModel: viewModel)
            }
            .sheet(isPresented: $viewModel.showShareSheet) {
                if let url = viewModel.exportURL {
                    ShareSheet(items: [url])
                }
            }
            .confirmationDialog("Öğrenci Listesi Export", isPresented: $showingExportSheet) {
                Button("CSV olarak Export Et") {
                    viewModel.exportStudents()
                }
                Button("İptal", role: .cancel) { }
            }
            .alert("Öğrenciyi Sil", isPresented: $showingDeleteConfirmation) {
                Button("Sil", role: .destructive) {
                    if let student = studentToDelete {
                        viewModel.deleteStudent(student)
                    }
                }
                Button("İptal", role: .cancel) {
                    studentToDelete = nil
                }
            } message: {
                if let student = studentToDelete {
                    Text("'\(student.fullName)' isimli öğrenciyi silmek istediğine emin misiniz? Bu işlem geri alınamaz.")
                } else {
                    Text("Bu öğrenciyi silmek istediğine emin misiniz?")
                }
            }
            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(viewModel.alertMessage)
            }
        }
        .navigationViewStyle(.stack) // iPad'de yan yana görünümü engelle
        .accentColor(.ankaraLightBlue)
        .onAppear {
            if viewModel.students.isEmpty {
                viewModel.loadStudents()
            }
        }
    }
    
    // MARK: - Header Section (Büyük başlık + Logo)
    private var headerSection: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Öğrenciler")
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
    
    // MARK: - Search Section
    private var searchSection: some View {
        HStack {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.gray)
                
                TextField("Öğrenci ara (ad, soyad, numara)...", text: $viewModel.searchText)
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
    }
    
    // MARK: - Statistics Section
    private var statisticsSection: some View {
        HStack {
            Text(viewModel.statisticsText)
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
    
    // MARK: - Student List Section
    private var studentListSection: some View {
        Group {
            if viewModel.showEmptyState {
                EmptyStateView(
                    icon: "person.3",
                    title: "Öğrenci Bulunamadı",
                    message: viewModel.emptyStateMessage,
                    actionTitle: viewModel.canAddStudents ? "İlk Öğrenciyi Ekle" : nil
                ) {
                    viewModel.openAddStudentForm()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.filteredStudents) { student in
                            NavigationLink(destination: StudentDetailView(student: student)) {
                                StudentRowView(
                                    student: student,
                                    onDelete: {
                                        confirmDeleteStudent(student)
                                    },
                                    canDelete: viewModel.canAddStudents
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }
            }
        }
    }
    
    // MARK: - Actions
    private func confirmDeleteStudent(_ student: Student) {
        // Silme onay dialogu
        studentToDelete = student
        showingDeleteConfirmation = true
    }
}

// MARK: - StudentRowView
struct StudentRowView: View {
    let student: Student
    let onDelete: () -> Void
    let canDelete: Bool
    
    var body: some View {
        HStack (spacing: 12){
            // Öğrenci avatarı
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [Color.ankaraSuccess, Color.ankaraSuccess.opacity(0.7)]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 60, height: 60)
                    .shadow(color: Color.ankaraGold.opacity(0.3), radius: 4, x: 0, y: 2)
                
                Text(student.name.prefix(1).uppercased())
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
            }
            
            // Öğrenci bilgileri
            VStack(alignment: .leading, spacing: 6) {
                Text(student.fullName)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                HStack(spacing: 4) {
                    Image(systemName: "number")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(student.studentNumber)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                HStack(spacing: 4) {
                    Image(systemName: "phone.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(student.phoneNumber)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            VStack(spacing: 12) {
                // Detay ikonu - NavigationLink otomatik yönlendiriyor
                Image(systemName: "chevron.right")
                    .font(.body)
                    .foregroundColor(.ankaraLightBlue)
                    .frame(width: 32, height: 32)
                    .background(Color.ankaraLightBlue.opacity(0.1))
                    .cornerRadius(8)
                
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
    }
}

// MARK: - ShareSheet Helper
struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}




// MARK: - Preview
struct StudentListView_Previews: PreviewProvider {
    static var previews: some View {
        StudentListView()
            .environmentObject(NetworkManager.shared)
    }
}
