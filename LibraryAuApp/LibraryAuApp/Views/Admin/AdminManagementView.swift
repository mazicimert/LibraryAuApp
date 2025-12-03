//
//  AdminManagementView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 28.10.2025.
//

import SwiftUI

// MARK: - AdminManagementView
// Admin kullanıcı yönetimi ekranı (Sadece Süper Admin için)
struct AdminManagementView: View {
    
    // MARK: - Properties
    @ObservedObject var viewModel: AdminViewModel
    @EnvironmentObject var authService: AuthenticationService
    @EnvironmentObject var networkManager: NetworkManager
    @State private var showingApprovalSheet = false
    @State private var showingBulkApprovalConfirmation = false
    @State private var selectedAdmin: AdminUser?
    @State private var showingRejectConfirmation = false
    
    private var hasLogo: Bool {
        UIImage(named: "ankara_university_logo_black") != nil
    }
    
    // MARK: - Body
    var body: some View {
        NavigationView {
            ZStack {
                Color.clear
                
                VStack(spacing: 0) {
                    
                    // Büyük başlık ve logo bölümü
                    headerSection
                        .padding(.horizontal)
                        .padding(.top, 8)
                    
                    // Onay bekleyen uyarı banner'ı
                    if viewModel.hasPendingApprovals {
                        pendingApprovalBanner
                    }
                    
                    // İstatistikler
                    statisticsSection
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    
                    // Admin listesi
                    adminListSection
                }
                
                // Loading overlay
                if viewModel.showLoadingIndicator {
                    LoadingOverlayView(message: "Yükleniyor...", )
                }
            }
            .ankaraBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    // Toplu onaylama butonu
                    if viewModel.hasPendingApprovals {
                        Button(action: {
                            showingBulkApprovalConfirmation = true
                        }) {
                            Image(systemName: "checkmark.circle.badge.questionmark")
                                .font(.title3)
                                .foregroundStyle(Color.ankaraLightBlue)
                        }
                    }
                    
                    // Yeni admin ekleme butonu
                    if authService.isSuperAdmin && networkManager.isOnline {
                        Button(action: viewModel.openAddAdminForm) {
                            Image(systemName: "plus")
                                .font(.title3)
                                .foregroundStyle(Color.ankaraLightBlue)
                        }
                    }
                }
            }
            .sheet(isPresented: $viewModel.showAddAdminSheet) {
                AddAdminView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingApprovalSheet) {
                PendingApprovalsSheet(viewModel: viewModel,
                                      selectedAdmin: $selectedAdmin,
                                      showingRejectConfirmation: $showingRejectConfirmation)
            }
            .confirmationDialog(
                "Toplu Onaylama",
                isPresented: $showingBulkApprovalConfirmation,
                titleVisibility: .visible
            ) {
                Button("Tüm Bekleyen Adminleri Onayla") {
                    viewModel.performBulkApproval()
                }
                Button("İptal", role: .cancel) { }
            } message: {
                Text("\(viewModel.pendingAdminCount) admin onaylanacak. Devam etmek istediğinizden emin misiniz?")
            }
            
            
            .alert("Admin Reddet", isPresented: $showingRejectConfirmation) {
                Button("Reddet", role: .destructive) {
                    if let admin = selectedAdmin {
                        viewModel.performRejectAdmin(admin)
                    }
                }
                Button("İptal", role: .cancel) { }
            } message: {
                if let admin = selectedAdmin {
                    Text("'\(admin.displayName)' adminini reddetmek istediğinizden emin misiniz? Bu işlem, kullanıcının başvurusunu kalıcı olarak silecektir.")                }
            }
            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(viewModel.alertMessage)
            }
        }
        .navigationViewStyle(.stack)
        .accentColor(.ankaraLightBlue)
        .onAppear {
            if authService.isSuperAdmin && viewModel.adminUsers.isEmpty {
                viewModel.loadAdminUsers()
            }
        }
    }
    
    // MARK: - Header Section (Büyük başlık + Logo)
    private var headerSection: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Admin Yönetimi")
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
    
    // MARK: - Pending Approval Banner
    private var pendingApprovalBanner: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .font(.title3)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.pendingApprovalNotification ?? "")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text("Onay bekleyen adminler var")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button(action: { showingApprovalSheet = true }) {
                HStack(spacing: 4) {
                    Text("Görüntüle")
                    Image(systemName: "chevron.right")
                }
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.orange)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.orange.opacity(0.1))
    }
    
    // MARK: - Statistics Section
    private var statisticsSection: some View {
        let stats = viewModel.adminStatistics
        
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                AdminStatCard(
                    icon: "person.2",
                    title: "Toplam",
                    value: "\(stats.total)",
                    color: .blue
                )
                
                AdminStatCard(
                    icon: "checkmark.seal",
                    title: "Onaylı",
                    value: "\(stats.approved)",
                    color: .green
                )
                
                AdminStatCard(
                    icon: "clock.badge.questionmark",
                    title: "Bekleyen",
                    value: "\(stats.pending)",
                    color: .orange
                )
                
                AdminStatCard(
                    icon: "star.fill",
                    title: "Süper Admin",
                    value: "\(stats.superAdmins)",
                    color: .purple
                )
                
                AdminStatCard(
                    icon: "person.badge.key",
                    title: "Admin",
                    value: "\(stats.regularAdmins)",
                    color: .indigo
                )
            }
        }
    }
    
    // MARK: - Admin List Section
    private var adminListSection: some View {
        Group {
            if viewModel.showEmptyState {
                List{
                    EmptyStateView(
                        icon: "person.badge.key",
                        title: "Admin Bulunamadı",
                        message: viewModel.emptyStateMessage,
                        actionTitle: authService.isSuperAdmin ? "İlk Admini Ekle" : nil
                    ) {
                        viewModel.openAddAdminForm()
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 50)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
                .refreshable {
                    viewModel.refreshAdminUsers()
                }
            } else {
                List {
                    // Onay Bekleyen Adminler
                    if !viewModel.pendingAdmins.isEmpty {
                        Section(
                            header: HStack {
                                Image(systemName: "clock.badge.questionmark")
                                    .foregroundColor(.orange)
                                Text("Onay Bekleyenler")
                                    .foregroundColor(.orange)
                                
                                Spacer()
                                
                                Text("\(viewModel.pendingAdmins.count)")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(Color.orange)
                                    .cornerRadius(10)
                            }
                        ) {
                            ForEach(viewModel.pendingAdmins) { admin in
                                PendingAdminRowView(
                                    admin: admin,
                                    onApprove: {
                                        viewModel.approveAdmin(admin)
                                    },
                                    onReject: {
                                        selectedAdmin = admin
                                        showingRejectConfirmation = true
                                    }
                                )
                            }
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
                        }
                    }
                    
                    // Aktif Adminler (Onaylı)
                    if !viewModel.approvedAdmins.isEmpty {
                        Section(
                            header: HStack {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundColor(.green)
                                Text("Aktif Adminler")
                                    .foregroundColor(.green)
                                
                                Spacer()
                                
                                Text("\(viewModel.approvedAdmins.count)")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(Color.green)
                                    .cornerRadius(10)
                            }
                        ) {
                            ForEach(viewModel.approvedAdmins) { admin in
                                ApprovedAdminRowView(
                                    admin: admin,
                                    currentUserId: authService.currentUser?.uid,
                                    onRoleChange: { isSuperAdmin in
                                        viewModel.updateAdminRole(admin, isSuperAdmin: isSuperAdmin)
                                    },
                                    onDelete: {
                                        selectedAdmin = admin
                                        showingRejectConfirmation = true
                                    }
                                )
                            }
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
                        }
                    }
                }
                .listStyle(InsetGroupedListStyle())
                .scrollContentBackground(.hidden)
                .background(Color.clear)
                .refreshable {
                    viewModel.refreshAdminUsers()
                }
            }
        }
    }
}

// MARK: - AdminStatCard
struct AdminStatCard: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    
    // Light/Dark mod kontrolü
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(minWidth: 80)
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(
            color.opacity(colorScheme == .light ? 0.2 : 0.1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(colorScheme == .light ? 0.3 : 0.0), lineWidth: 1)
        )
        .cornerRadius(12)
    }
}

// MARK: - PendingAdminRowView
struct PendingAdminRowView: View {
    let admin: AdminUser
    let onApprove: () -> Void
    let onReject: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [Color.orange, Color.orange.opacity(0.7)]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 60, height: 60)
                    .shadow(color: Color.orange.opacity(0.3), radius: 4, x: 0, y: 2)
                
                Text(admin.displayName.prefix(1).uppercased())
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
            }
            
            // Admin bilgileri
            VStack(alignment: .leading, spacing: 6) {
                Text(admin.displayName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Text(admin.email)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                    Text(admin.createdAt.dateValue().turkishDateString)
                        .font(.caption)
                }
                .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Aksiyon butonları
            VStack(spacing: 8) {
                Button(action: onApprove) {
                    Image(systemName: "checkmark")
                        .font(.body)
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.green)
                        .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
                
                Button(action: onReject) {
                    Image(systemName: "xmark")
                        .font(.body)
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.red)
                        .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(.thinMaterial) // Buzlu cam efekti
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// MARK: - ApprovedAdminRowView
struct ApprovedAdminRowView: View {
    let admin: AdminUser
    let currentUserId: String?
    let onRoleChange: (Bool) -> Void
    let onDelete: () -> Void
    
    private var isCurrentUser: Bool {
        return admin.id == currentUserId
    }
    
    // Rolüne göre renk belirleme
    private var roleColor: Color {
        return admin.isSuperAdmin ? .purple : .blue
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [roleColor, roleColor.opacity(0.7)]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 60, height: 60)
                    .shadow(color: roleColor.opacity(0.3), radius: 4, x: 0, y: 2)
                
                Text(admin.displayName.prefix(1).uppercased())
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
            }
            
            // Admin bilgileri
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(admin.displayName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    if isCurrentUser {
                        Text("(Sen)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(roleColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(roleColor.opacity(0.1))
                            .cornerRadius(4)
                    }
                }
                
                Text(admin.email)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                // Rol Rozeti
                Text(admin.roleText)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(roleColor)
                    .cornerRadius(4)
            }
            
            Spacer()
            
            // Menü Butonu (StudentRowView stili)
            if !isCurrentUser {
                Menu {
                    Button {
                        onRoleChange(!admin.isSuperAdmin)
                    } label: {
                        Label(
                            admin.isSuperAdmin ? "Normal Admin Yap" : "Süper Admin Yap",
                            systemImage: admin.isSuperAdmin ? "person" : "star"
                        )
                    }
                    
                    Divider()
                    
                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        Label("Admini Sil", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.body)
                        .foregroundColor(.ankaraLightBlue) // veya roleColor
                        .frame(width: 32, height: 32)
                        .background(Color.ankaraLightBlue.opacity(0.1)) // veya roleColor.opacity(0.1)
                        .cornerRadius(8)
                        .rotationEffect(.degrees(90)) // Yatay 3 nokta yerine dikey istiyorsanız kaldırmayın
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(.thinMaterial) // Buzlu cam efekti
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// MARK: - PendingApprovalsSheet
struct PendingApprovalsSheet: View {
    @ObservedObject var viewModel: AdminViewModel
    @Environment(\.dismiss) var dismiss
    
    @Binding var selectedAdmin: AdminUser?
    @Binding var showingRejectConfirmation: Bool
    
    var body: some View {
        NavigationView {
            List {
                if viewModel.pendingAdmins.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.green)
                        
                        Text("Bekleyen Onay Yok")
                            .font(.title3)
                            .fontWeight(.bold)
                        
                        Text("Tüm admin başvuruları işlenmiş")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 60)
                } else {
                    ForEach(viewModel.pendingAdmins) { admin in
                        PendingAdminDetailCard(
                            admin: admin,
                            onApprove: {
                                viewModel.approveAdmin(admin)
                            },
                            onReject: {
                                selectedAdmin = admin
                                showingRejectConfirmation = true
                                dismiss() 
                            }
                        )
                    }
                }
            }
            .listStyle(InsetGroupedListStyle())
            .navigationTitle("Onay Bekleyenler")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !viewModel.pendingAdmins.isEmpty {
                        Button("Tümünü Onayla") {
                            viewModel.performBulkApproval()
                        }
                    }
                }
            }
        }
    }
}

// MARK: - PendingAdminDetailCard
struct PendingAdminDetailCard: View {
    let admin: AdminUser
    let onApprove: () -> Void
    let onReject: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.2))
                        .frame(width: 60, height: 60)
                    
                    Text(admin.displayName.prefix(1).uppercased())
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.orange)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(admin.displayName)
                        .font(.title3)
                        .fontWeight(.bold)
                    
                    Text(admin.email)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(icon: "calendar", text: "Kayıt: \(admin.createdAt.dateValue().turkishDateString)")
                InfoRow(icon: "envelope", text: admin.email)
                InfoRow(icon: "person.badge.key", text: "Rol: Admin")
            }
            
            HStack(spacing: 12) {
                Button(action: onApprove) {
                    HStack {
                        Image(systemName: "checkmark")
                        Text("Onayla")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.green)
                    .cornerRadius(10)
                }
                
                Button(action: onReject) {
                    HStack {
                        Image(systemName: "xmark")
                        Text("Reddet")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.red)
                    .cornerRadius(10)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
        .buttonStyle(.plain)
    }
}

// MARK: - InfoRow
struct InfoRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 20)
            
            Text(text)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - AddAdminView
struct AddAdminView: View {
    @ObservedObject var viewModel: AdminViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showPasswordRequirements = false
    @State private var showPassword = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.clear // ✅ EKLENDI
                
                ScrollView {
                    VStack(spacing: 24) {
                        
                        // Header Section
                        headerSection
                            .padding(.top, 20)
                        
                        // Admin Bilgileri
                        adminInfoSection
                        
                        // Yetki Seviyesi
                        permissionSection
                        
                        // Hatalar
                        if !viewModel.addAdminFormErrors.isEmpty {
                            errorsSection
                        }
                        
                        // Ekle Butonu
                        addButtonSection
                        
                        Spacer()
                    }
                    .padding(.horizontal, 24)
                }
            }
            .ankaraBackground() // ✅ EKLENDI: Tutarlı arka plan
            .navigationTitle("Yeni Admin Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
            .alert("Şifre Gereksinimleri", isPresented: $showPasswordRequirements) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text("• En az 6 karakter\n• En az bir harf\n• En az bir rakam")
            }
            .alert("Şifrenizi Girin", isPresented: $viewModel.showPasswordVerification) {
                SecureField("Süper Admin Şifresi", text: $viewModel.superAdminPassword)
                Button("Onayla") {
                    viewModel.addNewAdmin()
                }
                Button("İptal", role: .cancel) {
                    viewModel.superAdminPassword = ""
                }
            } message: {
                Text("Devam etmek için lütfen şifrenizi girin")
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.badge.plus.fill")
                .font(.system(size: 50))
                .foregroundColor(.ankaraBlue)
                .shadow(color: Color.ankaraBlue.opacity(0.3), radius: 8, x: 0, y: 4)
            
            Text("Yeni Admin Ekle")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Yeni admin hesabı oluşturun")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Admin Info Section
    private var adminInfoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Admin Bilgileri")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 16) {
                // Ad Soyad
                FormFieldView(
                    title: "Ad Soyad *",
                    placeholder: "Adınız Soyadınız",
                    text: $viewModel.newAdminDisplayName,
                    icon: "person.fill",
                    keyboardType: .default
                )
                
                // E-posta
                FormFieldView(
                    title: "E-posta *",
                    placeholder: "admin@example.com",
                    text: $viewModel.newAdminEmail,
                    icon: "envelope.fill",
                    keyboardType: .emailAddress
                )
                
                // Şifre
                SecureFormFieldView(
                    title: "Şifre *",
                    placeholder: "En az 6 karakter",
                    text: $viewModel.newAdminPassword,
                    showPassword: $showPassword,
                    icon: "lock.fill"
                )
                
                // Şifre Gereksinimleri Butonu
                Button(action: { showPasswordRequirements.toggle() }) {
                    HStack {
                        Image(systemName: "info.circle")
                        Text("Şifre gereksinimleri")
                    }
                    .font(.caption)
                    .foregroundColor(.ankaraBlue)
                }
            }
            .padding()
            .background(.thinMaterial)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
        }
    }
    
    // MARK: - Permission Section
    private var permissionSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Yetki Seviyesi")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 12) {
                Toggle(isOn: $viewModel.newAdminIsSuperAdmin) {
                    HStack {
                        Image(systemName: viewModel.newAdminIsSuperAdmin ? "star.fill" : "person.badge.key")
                            .foregroundColor(viewModel.newAdminIsSuperAdmin ? .purple : .blue)
                        Text("Süper Admin")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                }
                .tint(.purple)
                
                Divider()
                
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    Text("Süper adminler tüm yetkilere sahiptir ve diğer adminleri yönetebilir.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding()
            .background(.thinMaterial)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
        }
    }
    
    // MARK: - Errors Section
    private var errorsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                Text("Lütfen aşağıdaki hataları düzeltin")
                    .font(.headline)
                    .foregroundColor(.red)
            }
            
            ForEach(viewModel.addAdminFormErrors, id: \.self) { error in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .foregroundColor(.red)
                    Text(error)
                        .font(.subheadline)
                        .foregroundColor(.red)
                    Spacer()
                }
            }
        }
        .padding()
        .background(Color.red.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.red.opacity(0.3), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
    }
    
    // MARK: - Add Button Section
    private var addButtonSection: some View {
        Button(action: {
            viewModel.initiateAddNewAdmin()
        }) {
            HStack {
                if viewModel.isAddingAdmin {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: "person.badge.plus")
                    Text("Admin Ekle")
                }
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(addButtonBackground)
            .cornerRadius(12)
            .shadow(
                color: (!viewModel.isAddAdminFormValid || viewModel.isAddingAdmin) ? .clear : Color.ankaraBlue.opacity(0.3),
                radius: 8,
                x: 0,
                y: 4
            )
            .disabled(!viewModel.isAddAdminFormValid || viewModel.isAddingAdmin)
        }
        .padding(.top, 8)
    }
    
    // MARK: - Computed Property
    private var addButtonBackground: some View {
        Group {
            if !viewModel.isAddAdminFormValid || viewModel.isAddingAdmin {
                Color.gray.opacity(0.6)
            } else {
                LinearGradient(
                    gradient: Gradient(colors: [Color.ankaraBlue, Color.ankaraLightBlue]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
        }
    }
}

// MARK: - Preview
struct AdminManagementView_Previews: PreviewProvider {
    static var previews: some View {
        AdminManagementView(viewModel: AdminViewModel())
            .environmentObject(AuthenticationService.shared)
            .environmentObject(NetworkManager.shared)
    }
}
