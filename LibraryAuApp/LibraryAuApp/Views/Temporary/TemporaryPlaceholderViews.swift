//
//  TemporaryPlaceholderViews.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 18.09.2025.
//


import SwiftUI

// MARK: - Temporary Placeholder Views
// Bu dosya geçici placeholder view'ları içerir
// Gerçek implementasyonları tamamlandığında bu dosya silinecek

// MARK: - Placeholder AdminManagementView
// Admin yönetimi için geçici placeholder
struct AdminManagementView: View {
    var body: some View {
        NavigationView {
            VStack {
                Text("Admin Yönetimi - Geliştiriliyor")
                    .font(.title2)
                Spacer()
            }
            .navigationTitle("Adminler")
        }
    }
}

// MARK: - Placeholder LoginView
// Giriş ekranı için geçici placeholder
struct LoginView: View {
    var body: some View {
        VStack {
            Text("Login - Geliştiriliyor")
                .font(.title2)
            Spacer()
        }
        .navigationTitle("Giriş")
    }
}

// MARK: - Placeholder BookListView
// Kitap listesi için geçici placeholder
struct BookListView: View {
    var body: some View {
        NavigationView {
            VStack {
                Text("Kitap Listesi - Geliştiriliyor")
                    .font(.title2)
                Spacer()
            }
            .navigationTitle("Kitaplar")
        }
    }
}

// MARK: - Placeholder StudentListView
// Öğrenci listesi için geçici placeholder

struct StudentListView: View {
    var body: some View {
        NavigationView {
            VStack {
                Text("Öğrenci Listesi - Geliştiriliyor")
                    .font(.title2)
                Spacer()
            }
            .navigationTitle("Öğrenciler")
        }
    }
}

// MARK: - Placeholder BorrowedBooksView
// Ödünç kitaplar için geçici placeholder
struct BorrowedBooksView: View {
    var body: some View {
        NavigationView {
            VStack {
                Text("Ödünç Kitaplar - Geliştiriliyor")
                    .font(.title2)
                Spacer()
            }
            .navigationTitle("Ödünçler")
        }
    }
}


struct ProfileView: View {
    var body: some View {
        NavigationView {
            VStack {
                Text("Profil - Geliştiriliyor")
                    .font(.title2)
                Spacer()
            }
            .navigationTitle("Profil")
        }
    }
}


// MARK: - Previews
#Preview("Admin Management") {
    AdminManagementView()
}

#Preview("Login View") {
    LoginView()
}

#Preview("Books Tab") {
    BookListView()
}

#Preview("Students Tab") {
    StudentListView()
}

#Preview("Borrowed Books Tab") {
    BorrowedBooksView()
}

#Preview ("Profile View") {
    ProfileView()
}
