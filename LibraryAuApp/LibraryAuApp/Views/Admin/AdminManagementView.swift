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
    @StateObject private var viewModel = AdminViewModel()
    @EnvironmentObject var authService: AuthenticationService
    @EnvironmentObject var networkManager: NetworkManager
    @State private var showingApprovalSheet = false
    @State private var showingBulkApprovalConfirmation = false
    @State private var selectedAdmin: AdminUser?
    @State private var showingRejectConfirmation = false
    
    // MARK: - Body
    var body: some View {
        NavigationView {
            ZStack {
                VStack(spacing: 0) {
                    // Onay bekleyen uyarı banner'ı
                    if viewModel.hasPendingApprovals {
                        pendingApprovalBanner
                    }
                    
                    // İstatistikler
                    statisticsSection
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                    
                    // Admin listesi
                    adminListSection
                }
                
                // Loading overlay
                if viewModel.showLoadingIndicator {
                    LoadingOverlayView(message: "Yükleniyor...", )
                }
            }
            .navigationTitle("Admin Yönetimi")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    // Toplu onaylama butonu
                    if viewModel.hasPendingApprovals {
                        Button(action: {
                            showingBulkApprovalConfirmation = true
                        }) {
                            Image(systemName: "checkmark.circle.badge.questionmark")
                                .font(.title3)
                        }
                    }
                    
                    // Yeni admin ekleme butonu
                    if authService.isSuperAdmin && networkManager.isOnline {
                        Button(action: viewModel.openAddAdminForm) {
                            Image(systemName: "plus")
                                .font(.title3)
                        }
                    }
                }
            }
            .refreshable {
                viewModel.refreshAdminUsers()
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
        .onAppear {
            if authService.isSuperAdmin && viewModel.adminUsers.isEmpty {
                viewModel.loadAdminUsers()
            }
        }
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
            .padding(.horizontal)
        }
    }
    
    // MARK: - Admin List Section
    private var adminListSection: some View {
        Group {
            if viewModel.showEmptyState {
                EmptyStateView(
                    icon: "person.badge.key",
                    title: "Admin Bulunamadı",
                    message: viewModel.emptyStateMessage,
                    actionTitle: authService.isSuperAdmin ? "İlk Admini Ekle" : nil
                ) {
                    viewModel.openAddAdminForm()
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
                        }
                    }
                }
                .listStyle(InsetGroupedListStyle())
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
        .background(color.opacity(0.1))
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
                    .fill(Color.orange.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Text(admin.displayName.prefix(1).uppercased())
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.orange)
            }
            
            // Admin bilgileri
            VStack(alignment: .leading, spacing: 4) {
                Text(admin.displayName)
                    .font(.headline)
                
                Text(admin.email)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                    
                    Text("Kayıt: \(admin.createdAt.dateValue().turkishDateString)")
                        .font(.caption)
                }
                .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Aksiyon butonları
            VStack(spacing: 8) {
                Button(action: onApprove) {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark")
                        Text("Onayla")
                    }
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.green)
                    .cornerRadius(6)
                }
                
                Button(action: onReject) {
                    HStack(spacing: 4) {
                        Image(systemName: "xmark")
                        Text("Reddet")
                    }
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.red)
                    .cornerRadius(6)
                }
            }
        }
        .padding(.vertical, 8)
        .buttonStyle(.plain)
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
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(admin.isSuperAdmin ? Color.purple.opacity(0.2) : Color.blue.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Text(admin.displayName.prefix(1).uppercased())
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(admin.isSuperAdmin ? .purple : .blue)
            }
            
            // Admin bilgileri
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(admin.displayName)
                        .font(.headline)
                    
                    if isCurrentUser {
                        Text("(Sen)")
                            .font(.caption)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(4)
                    }
                }
                
                Text(admin.email)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    // Rol rozeti
                    Text(admin.roleText)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(admin.isSuperAdmin ? Color.purple : Color.blue)
                        .cornerRadius(4)
                    
                    // Kayıt tarihi
                    Text(admin.createdAt.dateValue().turkishDateString)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Menü
            if !isCurrentUser {
                Menu {
                    // Rol değiştirme
                    Button {
                        onRoleChange(!admin.isSuperAdmin)
                    } label: {
                        Label(
                            admin.isSuperAdmin ? "Normal Admin Yap" : "Süper Admin Yap",
                            systemImage: admin.isSuperAdmin ? "person" : "star"
                        )
                    }
                    
                    Divider()
                    
                    // Silme
                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        Label("Admini Sil", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(.vertical, 8)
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
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Admin Bilgileri")) {
                    TextField("Ad Soyad *", text: $viewModel.newAdminDisplayName)
                        .autocapitalization(.words)
                    
                    TextField("E-posta *", text: $viewModel.newAdminEmail)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    SecureField("Şifre *", text: $viewModel.newAdminPassword)
                    
                    Button(action: { showPasswordRequirements.toggle() }) {
                        HStack {
                            Image(systemName: "info.circle")
                            Text("Şifre gereksinimleri")
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                    }
                }
                
                Section(header: Text("Yetki Seviyesi")) {
                    Toggle("Süper Admin", isOn: $viewModel.newAdminIsSuperAdmin)
                    
                    Text("Süper adminler tüm yetkilere sahiptir ve diğer adminleri yönetebilir.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if !viewModel.addAdminFormErrors.isEmpty {
                    Section(header: Text("Hatalar")) {
                        ForEach(viewModel.addAdminFormErrors, id: \.self) { error in
                            Label(error, systemImage: "exclamationmark.circle")
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    }
                }
            }
            .navigationTitle("Yeni Admin Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Ekle") {
                        viewModel.initiateAddNewAdmin()
                    }
                    .disabled(!viewModel.isAddAdminFormValid || viewModel.isAddingAdmin)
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
}

// MARK: - Preview
struct AdminManagementView_Previews: PreviewProvider {
    static var previews: some View {
        AdminManagementView()
            .environmentObject(AuthenticationService.shared)
            .environmentObject(NetworkManager.shared)
    }
}
