//
//  StudentDetailView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 15.10.2025.
//

import SwiftUI


// MARK: - StudentDetailView
struct StudentDetailView: View {
    let student: Student
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    
                    // Öğrenci Profil Bilgileri
                    studentProfileSection
                    
                    Divider()
                    
                    // Aktif Ödünç Kitaplar
                    activeBorrowsSection
                    
                    Divider()
                    
                    // Ödünç Geçmişi
                    borrowHistorySection
                    
                    Spacer()
                }
                .padding()
            }
            .ankaraBackground()
            .navigationTitle("Öğrenci Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            // Öğrencinin ödünç bilgilerini yükle
            loadStudentBorrowData()
        }
    }
    
    private var studentProfileSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Profil Başlığı
            HStack {
                ZStack {
                    Circle()
                        .fill(Color.ankaraSuccess.opacity(0.3))
                        .frame(width: 80, height: 80)
                    
                    Text(student.name.prefix(1).uppercased())
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.ankaraSuccess)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text(student.fullName)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Öğrenci No: \(student.studentNumber)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("Kayıt: \(student.createdAt.dateValue().turkishDateString)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            
            // İletişim Bilgileri
            VStack(alignment: .leading, spacing: 8) {
                Text("İletişim Bilgileri")
                    .font(.headline)
                
                HStack {
                    Image(systemName: "phone.fill")
                        .foregroundColor(.ankaraSuccess)
                        .frame(width: 20)
                    
                    Text(student.phoneNumber)
                        .font(.subheadline)
                }
            }
        }
    }
    
    private var activeBorrowsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Aktif Ödünç Kitaplar")
                .font(.headline)
            
            // Bu kısım borrowingViewModel'den veri çekecek
            Text("Aktif ödünç kitap bilgileri yüklenecek...")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .italic()
        }
    }
    
    private var borrowHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ödünç Geçmişi")
                .font(.headline)
            
            // Bu kısım borrowingViewModel'den veri çekecek
            Text("Ödünç geçmişi bilgileri yüklenecek...")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .italic()
        }
    }
    
    private func loadStudentBorrowData() {
        // TODO: Öğrencinin ödünç bilgilerini yükle
        // borrowingViewModel ile öğrenciye özel ödünç verileri çekilecek
    }
}


