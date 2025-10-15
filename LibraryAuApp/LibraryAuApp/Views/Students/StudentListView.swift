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
    @State private var selectedStudentForDetail: Student?
    @State private var showingExportSheet = false
    
    // MARK: - Body
    var body: some View {
        NavigationView {
            ZStack {
                // Ana içerik
                VStack(spacing: 0) {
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
            .navigationTitle("Öğrenciler")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    // Export butonu
                    if !viewModel.students.isEmpty {
                        Button(action: { showingExportSheet = true }) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.title3)
                        }
                    }
                    
                    // Öğrenci ekleme butonu
                    if viewModel.canAddStudents {
                        Button(action: viewModel.openAddStudentForm) {
                            Image(systemName: "plus")
                                .font(.title3)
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
            .sheet(item: $selectedStudentForDetail) { student in
                StudentDetailView(student: student)
            }
            .confirmationDialog("Öğrenci Listesi Export", isPresented: $showingExportSheet) {
                Button("CSV olarak Export Et") {
                    viewModel.exportStudents()
                }
                Button("İptal", role: .cancel) { }
            }
            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(viewModel.alertMessage)
            }
        }
        .onAppear {
            if viewModel.students.isEmpty {
                viewModel.loadStudents()
            }
        }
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
                List {
                    ForEach(viewModel.filteredStudents) { student in
                        StudentRowView(
                            student: student,
                            onTap: {
                                selectedStudentForDetail = student
                            },
                            onDelete: {
                                confirmDeleteStudent(student)
                            },
                            canDelete: viewModel.canAddStudents
                        )
                    }
                }
                .listStyle(PlainListStyle())
            }
        }
    }
    
    // MARK: - Actions
    private func confirmDeleteStudent(_ student: Student) {
        // Silme onay dialogu
        viewModel.deleteStudent(student)
    }
}

// MARK: - StudentRowView
struct StudentRowView: View {
    let student: Student
    let onTap: () -> Void
    let onDelete: () -> Void
    let canDelete: Bool
    
    var body: some View {
        HStack {
            // Öğrenci avatarı
            VStack {
                ZStack {
                    Circle()
                        .fill(Color.ankaraGold.opacity(0.2))
                        .frame(width: 50, height: 50)
                    
                    Text(student.name.prefix(1).uppercased())
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.ankaraGold)
                }
                
                Spacer()
            }
            
            // Öğrenci bilgileri
            VStack(alignment: .leading, spacing: 6) {
                Text(student.fullName)
                    .font(.headline)
                    .lineLimit(1)
                
                HStack {
                    Image(systemName: "number")
                        .foregroundColor(.ankaraLightBlue)
                        .font(.caption)
                    
                    Text(student.studentNumber)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Image(systemName: "phone")
                        .foregroundColor(.ankaraSuccess)
                        .font(.caption)
                    
                    Text(student.phoneNumber)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Sağ taraf aksiyonlar
            VStack(spacing: 8) {
                Button(action: onTap) {
                    Image(systemName: "info.circle")
                        .font(.title3)
                        .foregroundColor(.ankaraLightBlue)
                }
                
                if canDelete {
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .font(.title3)
                            .foregroundColor(.ankaraDanger)
                    }
                }
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}




// MARK: - Preview
struct StudentListView_Previews: PreviewProvider {
    static var previews: some View {
        StudentListView()
            .environmentObject(NetworkManager.shared)
    }
}
