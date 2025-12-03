//
//  BorrowedBooksView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 22.10.2025.
//

import SwiftUI

// MARK: - BorrowedBooksView
// Ödünç alınan kitaplar listesi ekranı
struct BorrowedBooksView: View {
    
    // MARK: - Properties
    @StateObject private var viewModel = BorrowingViewModel()
    @EnvironmentObject var networkManager: NetworkManager
    @EnvironmentObject var authService: AuthenticationService
    @State private var showingOverdueAlert = false
    @State private var selectedBorrowRecord: BorrowedBook?
    @State private var showingReturnConfirmation = false
    @State private var showingDetailSheet = false
    @State private var showingMonthlyReport = false
    @State private var monthlyReportData: MonthlyBorrowReport?
    @State private var showingMostBorrowedSheet = false
    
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
                    
                    // Gecikme uyarısı
                    if viewModel.hasOverdueWarning {
                        overdueWarningBanner
                    }
                    
                    // Filtre ve arama
                    filterSection
                        .padding(.horizontal)
                        .padding(.top, 8)
                    
                    // İstatistikler
                    statisticsSection
                        .padding(.horizontal)
                    
                    // Liste
                    borrowedBooksListSection
                }
                
                if viewModel.showLoadingIndicator {
                    LoadingOverlayView(message: "Yükleniyor...")
                }
            }
            .ankaraBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    // Rapor butonu
                    Menu {
                        Button("Aylık Rapor") {
                            generateMonthlyReport()
                        }
                        
                        Button("Gecikmiş Kitaplar") {
                            showOverdueBooks()
                        }
                        
                        Button("En Çok Ödünç Alınan") {
                            showMostBorrowedBooks()
                        }
                    } label: {
                        Image(systemName: "chart.bar")
                            .font(.title3)
                            .foregroundStyle(Color.ankaraLightBlue)
                        
                    }
                    
                    // Yeni ödünç verme butonu
                    if viewModel.canManageBorrowing {
                        Button(action: viewModel.openBorrowBookForm) {
                            Image(systemName: "plus")
                                .font(.title3)
                                .foregroundStyle(Color.ankaraLightBlue)
                        }
                    }
                }
            }
            .sheet(isPresented: $viewModel.showBorrowBookSheet) {
                BorrowBookView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingDetailSheet) {
                if let record = selectedBorrowRecord {
                    BorrowDetailSheet(
                        borrowRecord: record,
                        studentInfo: viewModel.getStudentInfo(for: record),
                        bookInfo: viewModel.getBookInfo(for: record)
                    )
                }
            }
            .sheet(isPresented: $showingMostBorrowedSheet) {
                MostBorrowedBooksSheet(viewModel: viewModel)
            }
            .alert("Kitap İade", isPresented: $showingReturnConfirmation) {
                Button("İade Al", role: .destructive) {
                    if let record = selectedBorrowRecord {
                        viewModel.returnBook(record)
                    }
                }
                Button("İptal", role: .cancel) { }
            } message: {
                if let record = selectedBorrowRecord,
                   let studentInfo = viewModel.getStudentInfo(for: record),
                   let bookInfo = viewModel.getBookInfo(for: record).template {
                    Text("'\(bookInfo.title)' kitabını \(studentInfo.fullName) öğrencisinden iade almak istediğinizden emin misiniz?")
                }
            }
            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(viewModel.alertMessage)
            }
            .alert("Aylık Rapor", isPresented: $showingMonthlyReport) {
                Button("Tamam", role: .cancel) { }
            } message: {
                if let report = monthlyReportData {
                    Text("""
                                \(report.monthName) \(String(report.year))
                                
                                📚 Toplam Ödünç: \(String(report.totalBorrows))
                                ✅ Toplam İade: \(String(report.totalReturns))
                                📖 Aktif Ödünç: \(String(report.activeBorrows))
                                """)
                }
            }
        }
        .navigationViewStyle(.stack)
        .accentColor(.ankaraLightBlue)
        .onAppear {
            if viewModel.borrowedBooks.isEmpty {
                viewModel.loadData()
            }
            
            // Gecikme kontrolü yap
            viewModel.checkOverdueBooks()
        }
    }
    
    // MARK: - Header Section (Büyük başlık + Logo)
    private var headerSection: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Ödünç Kitaplar")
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
    
    // MARK: - Overdue Warning Banner
    private var overdueWarningBanner: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.red)
            
            Text(viewModel.overdueWarningMessage)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.red)
            
            Spacer()
            
            Button("Görüntüle") {
                viewModel.filterOption = .overdue
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(Color.red)
            .foregroundColor(.white)
            .cornerRadius(6)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color.red.opacity(0.1))
    }
    
    // MARK: - Filter Section
    private var filterSection: some View {
        VStack(spacing: 12) {
            // Arama
            HStack {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    
                    TextField("Öğrenci veya kitap ara...", text: $viewModel.searchText)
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
            
            // Filtre butonları
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(BorrowFilterOption.allCases, id: \.self) { option in
                        FilterChip(
                            title: option.displayName,
                            icon: option.icon,
                            isSelected: viewModel.filterOption == option,
                            count: getFilterCount(for: option)
                        ) {
                            viewModel.filterOption = option
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }
    
    // MARK: - Statistics Section
    private var statisticsSection: some View {
        let stats = viewModel.statisticsInfo
        
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                EnhancedStatCard(title: "Toplam", value: "\(stats.total)", color: .gray, subtitle: "İşlem")
                EnhancedStatCard(title: "Aktif", value: "\(stats.active)", color: .blue, subtitle: "Ödünçte")
                EnhancedStatCard(title: "Gecikmiş", value: "\(stats.overdue)", color: .red, subtitle: "Kitap")
                EnhancedStatCard(title: "İade", value: "\(stats.returned)", color: .green, subtitle: "Edildi")
                
                // Oran bilgisi
                if stats.total > 0 {
                    EnhancedStatCard(
                        title: "İade Oranı",
                        value: "\(Int(stats.returnRate))%",
                        color: .purple,
                        subtitle: "Başarı"
                    )
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
    }
    
    // MARK: - Borrowed Books List Section
    private var borrowedBooksListSection: some View {
        Group {
            if viewModel.showEmptyState {
                ScrollView {
                    EmptyStateView(
                        icon: "book",
                        title: "Kayıt Bulunamadı",
                        message: viewModel.emptyStateMessage,
                        actionTitle: viewModel.canManageBorrowing ? "Kitap Ödünç Ver" : nil
                    ) {
                        viewModel.openBorrowBookForm()
                    }
                    .padding(.top, 50)
                }
                .refreshable {
                    viewModel.refreshData()
                }
            } else {
                List {
                    ForEach(viewModel.filteredBorrowedBooks) { borrowRecord in
                        BorrowedBookRowView(
                            borrowRecord: borrowRecord,
                            studentInfo: viewModel.getStudentInfo(for: borrowRecord),
                            bookInfo: viewModel.getBookInfo(for: borrowRecord),
                            onReturn: {
                                selectedBorrowRecord = borrowRecord
                                showingReturnConfirmation = true
                            },
                            onViewDetails: {
                                selectedBorrowRecord = borrowRecord
                                showingDetailSheet = true
                            },
                            canReturn: viewModel.canManageBorrowing && !borrowRecord.isReturned
                        )
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                }
                .listStyle(PlainListStyle())
                .scrollContentBackground(.hidden)
                .refreshable {
                    viewModel.refreshData()
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func getFilterCount(for option: BorrowFilterOption) -> Int? {
        switch option {
        case .all:
            return nil // Tümü için sayı gösterme
        case .active:
            return viewModel.statisticsInfo.active
        case .returned:
            return viewModel.statisticsInfo.returned
        case .overdue:
            return viewModel.statisticsInfo.overdue
        }
    }
    
    private func generateMonthlyReport() {
        let report = viewModel.getMonthlyBorrowReport()
        // Rapor gösterimi veya export işlemi
        monthlyReportData = report
        showingMonthlyReport = true
    }
    
    private func showOverdueBooks() {
        viewModel.filterOption = .overdue
    }
    
    private func showMostBorrowedBooks() {
        showingMostBorrowedSheet = true
    }
}
// MARK: - FilterChip
struct FilterChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let count: Int?
    let onTap: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            // Haptic feedback
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
            onTap()
        }) {
            HStack(spacing: 6) {
                // Icon
                Image(systemName: icon)
                    .font(.caption)
                
                // Title
                Text(title)
                    .font(.system(size: 14, weight: isSelected ? .semibold : .medium))
                
                // Count badge (opsiyonel)
                if let count = count {
                    Text("(\(count))")
                        .font(.caption2)
                        .opacity(isSelected ? 1.0 : 0.8)
                }
                
                // Seçili ise check icon göster
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption2)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Group {
                    if isSelected {
                        // Gradient background for selected state
                        LinearGradient(
                            gradient: Gradient(colors: [Color.ankaraBlue, Color.ankaraLightBlue]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    } else {
                        // Subtle background for unselected state
                        Color(.systemGray6)
                    }
                }
            )
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(
                        isSelected ? Color.ankaraBlue.opacity(0.3) : Color.clear,
                        lineWidth: 2
                    )
            )
            .shadow(
                color: isSelected ? Color.ankaraBlue.opacity(0.3) : Color.black.opacity(0.05),
                radius: isSelected ? 6 : 2,
                x: 0,
                y: isSelected ? 3 : 1
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
            .animation(.easeInOut(duration: 0.1), value: isPressed)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    isPressed = true
                }
                .onEnded { _ in
                    isPressed = false
                }
        )
    }
}

// MARK: - Enhanced StatCard
struct EnhancedStatCard: View {
    let title: String
    let value: String
    let color: Color
    let subtitle: String?
    
    @Environment(\.colorScheme) var colorScheme
    
    init(title: String, value: String, color: Color, subtitle: String? = nil) {
        self.title = title
        self.value = value
        self.color = color
        self.subtitle = subtitle
    }
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .opacity(0.8)
            }
        }
        .frame(minWidth: 70)
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            // Light Mode ise daha koyu (%15-20), Dark Mode ise daha şeffaf (%10)
            color.opacity(colorScheme == .light ? 0.2 : 0.1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(color.opacity(colorScheme == .light ? 0.3 : 0.0), lineWidth: 1)
        )
        .cornerRadius(8)
    }
}
// MARK: - Enhanced BorrowedBookRowView
// Modern ve BookRowView ile tutarlı tasarım
struct BorrowedBookRowView: View {
    let borrowRecord: BorrowedBook
    let studentInfo: Student?
    let bookInfo: (copy: BookCopy?, template: BookTemplate?)
    let onReturn: () -> Void
    let onViewDetails: () -> Void
    let canReturn: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Sol taraf: Kitap ikonu - BookRowView ile aynı stil
            Image(systemName: "book.fill")
                .font(.title)
                .foregroundColor(.white)
                .frame(width: 60, height: 60)
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            statusGradientColors.0,
                            statusGradientColors.1
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(12)
                .shadow(color: statusGradientColors.0.opacity(0.3), radius: 4, x: 0, y: 2)
            
            // Orta: Bilgiler
            VStack(alignment: .leading, spacing: 6) {
                // Kitap başlığı
                Text(bookInfo.template?.title ?? "Bilinmeyen Kitap")
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                // Öğrenci bilgisi
                HStack(spacing: 4) {
                    Image(systemName: "person.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(studentInfo?.fullName ?? "Bilinmeyen Öğrenci")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                // Barkod bilgisi
                if let barcode = bookInfo.copy?.barcode {
                    HStack(spacing: 4) {
                        Image(systemName: "barcode.viewfinder")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text(barcode)
                            .font(.caption)
                            .monospaced()
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
                
                // Durum rozeti
                StatusBadge(borrowRecord: borrowRecord)
            }
            
            Spacer()
            
            // Sağ taraf: Butonlar - BookRowView ile aynı stil
            VStack(spacing: 12) {
                // Detay butonu
                Button(action: onViewDetails) {
                    Image(systemName: "chevron.right")
                        .font(.body)
                        .foregroundColor(.ankaraLightBlue)
                        .frame(width: 32, height: 32)
                        .background(Color.ankaraLightBlue.opacity(0.1))
                        .cornerRadius(8)
                }
                
                // İade butonu (sadece iade edilmemiş kitaplar için)
                if canReturn {
                    Button(action: {}) {
                        Image(systemName: "arrow.uturn.backward.circle.fill")
                            .font(.body)
                            .foregroundColor(.white)
                            .frame(width: 32, height: 32)
                            .background(Color.green)
                            .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .highPriorityGesture(
                        TapGesture().onEnded { _ in
                            onReturn()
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
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(borderColorForRecord, lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onViewDetails)
    }
    
    // MARK: - Computed Properties
    
    /// Duruma göre gradient renkleri
    private var statusGradientColors: (Color, Color) {
        if borrowRecord.isReturned {
            return (Color.green, Color.green.opacity(0.7))
        } else if borrowRecord.isOverdue {
            return (Color.red, Color.orange)
        } else {
            return (Color.ankaraBlue, Color.ankaraLightBlue)
        }
    }
    
    private var borderColorForRecord: Color {
        if borrowRecord.isReturned {
            return Color.green.opacity(0.3)
        } else if borrowRecord.isOverdue {
            return Color.red.opacity(0.3)
        } else {
            return Color.gray.opacity(0.2)
        }
    }
}

// MARK: - StatusBadge (Geliştirilmiş)
struct StatusBadge: View {
    let borrowRecord: BorrowedBook
    
    var body: some View {
        HStack(spacing: 4) {
            Text(borrowRecord.statusEmoji)
                .font(.caption)
            
            Text(borrowRecord.statusText)
                .font(.caption2)
                .fontWeight(.medium)
            
            // Kalan/Geçen gün bilgisi
            if !borrowRecord.isReturned {
                Text("•")
                    .font(.caption2)
                    .opacity(0.5)
                
                if borrowRecord.isOverdue {
                    Text("\(borrowRecord.overdueDays)g")
                        .font(.caption2)
                        .fontWeight(.bold)
                } else {
                    Text("\(borrowRecord.remainingDays)g")
                        .font(.caption2)
                        .fontWeight(.medium)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(backgroundColorForStatus)
        .foregroundColor(textColorForStatus)
        .cornerRadius(8)
    }
    
    private var backgroundColorForStatus: Color {
        if borrowRecord.isReturned {
            return Color.green.opacity(0.15)
        } else if borrowRecord.isOverdue {
            return Color.red.opacity(0.15)
        } else {
            return Color.ankaraLightBlue.opacity(0.15)
        }
    }
    
    private var textColorForStatus: Color {
        if borrowRecord.isReturned {
            return Color.green
        } else if borrowRecord.isOverdue {
            return Color.red
        } else {
            return Color.ankaraLightBlue
        }
    }
}

// MARK: - BorrowDetailSheet
struct BorrowDetailSheet: View {
    let borrowRecord: BorrowedBook
    let studentInfo: Student?
    let bookInfo: (copy: BookCopy?, template: BookTemplate?)
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    
                    // Durum özeti
                    statusSummarySection
                    
                    Divider()
                    
                    // Öğrenci detayları
                    studentDetailSection
                    
                    Divider()
                    
                    // Kitap detayları
                    bookDetailSection
                    
                    Divider()
                    
                    // Tarih bilgileri
                    dateInformationSection
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Ödünç Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private var statusSummarySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Durum")
                .font(.headline)
            
            StatusBadge(borrowRecord: borrowRecord)
        }
    }
    
    private var studentDetailSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Öğrenci Bilgileri")
                .font(.headline)
            
            if let student = studentInfo {
                VStack(alignment: .leading, spacing: 12) {
                    // İsim
                    DetailRow(
                        icon: "person.fill",
                        title: "Ad Soyad",
                        value: student.fullName,
                        iconColor: .green
                    )
                    
                    // Öğrenci Numarası
                    DetailRow(
                        icon: "number",
                        title: "Öğrenci No",
                        value: student.studentNumber,
                        iconColor: .blue
                    )
                    
                    // Telefon
                    DetailRow(
                        icon: "phone.fill",
                        title: "Telefon",
                        value: student.phoneNumber,
                        iconColor: .orange
                    )
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
            } else {
                Text("Öğrenci bilgisi bulunamadı")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
            }
        }
    }
    
    private var bookDetailSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Kitap Bilgileri")
                .font(.headline)
            
            if let template = bookInfo.template, let copy = bookInfo.copy {
                VStack(alignment: .leading, spacing: 12) {
                    // Kitap Başlığı
                    DetailRow(
                        icon: "book.fill",
                        title: "Kitap Adı",
                        value: template.title,
                        iconColor: .blue
                    )
                    
                    // Yazar
                    DetailRow(
                        icon: "person.text.rectangle",
                        title: "Yazar",
                        value: template.author,
                        iconColor: .purple
                    )
                    
                    // ISBN
                    DetailRow(
                        icon: "barcode",
                        title: "ISBN",
                        value: template.isbn,
                        iconColor: .orange
                    )
                    
                    // Barkod
                    DetailRow(
                        icon: "barcode.viewfinder",
                        title: "Barkod",
                        value: copy.barcode,
                        iconColor: .green
                    )
                    
                    // Kopya Numarası
                    DetailRow(
                        icon: "number.circle",
                        title: "Kopya No",
                        value: "#\(copy.copyNumber)",
                        iconColor: .indigo
                    )
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
            } else {
                Text("Kitap bilgisi bulunamadı")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
            }
        }
    }
    
    private var dateInformationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tarih Bilgileri")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 12) {
                // Ödünç Alma Tarihi
                DetailRow(
                    icon: "calendar.badge.plus",
                    title: "Ödünç Tarihi",
                    value: borrowRecord.borrowDateText,
                    iconColor: .blue
                )
                
                // Teslim Tarihi (Son Tarih)
                DetailRow(
                    icon: borrowRecord.isOverdue ? "calendar.badge.exclamationmark" : "calendar.badge.clock",
                    title: "Teslim Tarihi",
                    value: borrowRecord.dueDateText,
                    iconColor: borrowRecord.isOverdue ? .red : .orange
                )
                
                // Kalan/Geçen Süre
                if !borrowRecord.isReturned {
                    if borrowRecord.isOverdue {
                        DetailRow(
                            icon: "exclamationmark.triangle.fill",
                            title: "Gecikme",
                            value: "\(borrowRecord.overdueDays) gün gecikmiş",
                            iconColor: .red
                        )
                    } else {
                        DetailRow(
                            icon: "clock.fill",
                            title: "Kalan Süre",
                            value: "\(borrowRecord.remainingDays) gün",
                            iconColor: .green
                        )
                    }
                }
                
                // İade Tarihi (Eğer iade edildiyse)
                if borrowRecord.isReturned, let returnDateText = borrowRecord.returnDateText {
                    DetailRow(
                        icon: "checkmark.circle.fill",
                        title: "İade Tarihi",
                        value: returnDateText,
                        iconColor: .green
                    )
                    
                    // İade Durumu
                    if borrowRecord.isOverdue {
                        DetailRow(
                            icon: "info.circle.fill",
                            title: "Durum",
                            value: "Geç iade edildi",
                            iconColor: .orange
                        )
                    } else {
                        DetailRow(
                            icon: "info.circle.fill",
                            title: "Durum",
                            value: "Zamanında iade edildi",
                            iconColor: .green
                        )
                    }
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(10)
        }
    }
}


// MARK: - DetailRow
struct DetailRow: View {
    let icon: String
    let title: String
    let value: String
    let iconColor: Color
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(iconColor)
                .frame(width: 24, height: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            }
            
            Spacer()
        }
    }
}


// MARK: - MostBorrowedBooksSheet
struct MostBorrowedBooksSheet: View {
    @ObservedObject var viewModel: BorrowingViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                let mostBorrowed = viewModel.getMostBorrowedBooks(limit: 10)
                
                if mostBorrowed.isEmpty {
                    ContentUnavailableView(
                        "Henüz Veri Yok",
                        systemImage: "book.closed",
                        description: Text("Henüz ödünç alınan kitap bulunmuyor")
                    )
                } else {
                    ForEach(Array(mostBorrowed.enumerated()), id: \.offset) { index, item in
                        HStack(spacing: 12) {
                            // Sıralama
                            ZStack {
                                Circle()
                                    .fill(rankColor(for: index))
                                    .frame(width: 36, height: 36)
                                
                                Text("\(index + 1)")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }
                            
                            // Kitap Bilgileri
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.template.title)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .lineLimit(2)
                                
                                Text(item.template.author)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            // Ödünç Sayısı
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(String(item.count))")
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .foregroundColor(.blue)
                                
                                Text("kez")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("En Çok Ödünç Alınan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func rankColor(for index: Int) -> Color {
        switch index {
        case 0: return .yellow      // 1. sıra - Altın
        case 1: return .gray        // 2. sıra - Gümüş
        case 2: return .orange      // 3. sıra - Bronz
        default: return .blue       // Diğerleri - Mavi
        }
    }
}


// MARK: - Preview
struct BorrowedBooksView_Previews: PreviewProvider {
    static var previews: some View {
        BorrowedBooksView()
            .environmentObject(NetworkManager.shared)
            .environmentObject(AuthenticationService.shared)
    }
}
