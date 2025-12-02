//
//  StudentListViewModel.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 7.10.2025.
//

import Foundation
import Combine
import SwiftUI

// MARK: - StudentListViewModel
// Öğrenci listesi ve öğrenci yönetimi işlemlerini yöneten ViewModel
@MainActor
class StudentListViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var students: [Student] = []
    @Published var filteredStudents: [Student] = []
    @Published var searchText = ""
    @Published var isLoading = false
    @Published var loadingState: LoadingState = .idle
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    
    // Add student properties
    @Published var showAddStudentSheet = false
    @Published var newStudentName = ""
    @Published var newStudentSurname = ""
    @Published var newStudentNumber = ""
    @Published var newStudentPhoneNumber = ""
    @Published var isAddingStudent = false
    
    // Paylaşım ekranını kontrol etmek için
    @Published var exportURL: URL? = nil
    @Published var showShareSheet = false
    
    // MARK: - Private Properties
    private let firebaseService = FirebaseService.shared
    private let networkManager = NetworkManager.shared
    private let authService = AuthenticationService.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    var canAddStudents: Bool {
        return authService.hasPermission(.manageStudents) && networkManager.isOnline
    }
    
    var isAddStudentFormValid: Bool {
        return !newStudentName.trimmed.isEmpty &&
        newStudentName.trimmed.count >= 2 &&
        !newStudentSurname.trimmed.isEmpty &&
        newStudentSurname.trimmed.count >= 2 &&
        newStudentNumber.trimmed.count == 8 &&
        !newStudentPhoneNumber.trimmed.isEmpty &&
        validatePhoneNumber(newStudentPhoneNumber) &&
        isStudentNumberUnique(newStudentNumber.trimmed)
    }
    
    var studentsCount: Int {
        return students.count
    }
    
    var filteredStudentsCount: Int {
        return filteredStudents.count
    }
    
    // MARK: - Init
    init() {
        setupBindings()
        loadStudents()
    }
    
    // MARK: - Setup Bindings
    private func setupBindings() {
        // Search text değişikliklerini dinle
        $searchText
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] _ in
                self?.filterStudents()
            }
            .store(in: &cancellables)
        
        // Network durumu değişikliklerini dinle
        networkManager.$isOnline
            .sink { [weak self] isOnline in
                if isOnline && self?.students.isEmpty == true {
                    self?.loadStudents()
                }
            }
            .store(in: &cancellables)
    }
}

// MARK: - Data Loading
extension StudentListViewModel {
    
    /// Öğrencileri yükle
    func loadStudents() {
        guard networkManager.isOnline else {
            loadingState = .error("İnternet bağlantısı gereklidir")
            return
        }
        
        guard !isLoading else {
            print("⏳ Zaten yükleme devam ediyor")
            return
        }
        
        isLoading = true
        loadingState = .loading
        
        firebaseService.fetchStudents()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    
                    if case .failure(let error) = completion {
                        self?.loadingState = .error(error.localizedDescription)
                        self?.showAlert(
                            title: "Yükleme Hatası",
                            message: "Öğrenciler yüklenirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] students in
                    self?.students = students
                    self?.filterStudents()
                    self?.loadingState = .success
                    
                    print("✅ \(students.count) öğrenci başarıyla yüklendi")
                }
            )
            .store(in: &cancellables)
    }
    
    /// Öğrencileri yenile
    func refreshStudents() {
        loadStudents()
    }
}

// MARK: - Filtering & Search
extension StudentListViewModel {
    
    /// Öğrencileri filtrele
    private func filterStudents() {
        var filtered = students
        
        // Arama filtresi
        if !searchText.trimmed.isEmpty {
            let searchTerm = searchText.searchNormalized
            filtered = filtered.filter { student in
                student.name.searchNormalized.contains(searchTerm) ||
                student.surname.searchNormalized.contains(searchTerm) ||
                student.fullName.searchNormalized.contains(searchTerm) ||
                student.studentNumber.searchNormalized.contains(searchTerm) ||
                student.phoneNumber.contains(searchTerm)
            }
        }
        
        filteredStudents = filtered.sorted { $0.name < $1.name }
    }
    
    /// Arama metnini temizle
    func clearSearch() {
        searchText = ""
    }
    
    /// Öğrenci numarası ile ara
    func searchByStudentNumber(_ studentNumber: String) {
        searchText = studentNumber
        filterStudents()
        
        if let foundStudent = filteredStudents.first(where: { $0.studentNumber == studentNumber }) {
            showAlert(
                title: "Öğrenci Bulundu",
                message: "\(foundStudent.fullName) - \(foundStudent.studentNumber)"
            )
        } else {
            showAlert(
                title: "Öğrenci Bulunamadı",
                message: "Bu numaraya sahip öğrenci bulunamadı: \(studentNumber)"
            )
        }
    }
}

// MARK: - Student Management
extension StudentListViewModel {
    
    /// Yeni öğrenci ekle
    func addNewStudent() {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Öğrenci eklemek için internet bağlantısı gereklidir")
            return
        }
        
        guard authService.hasPermission(.manageStudents) else {
            showAlert(title: "Yetki Hatası", message: "Öğrenci ekleme yetkiniz yok")
            return
        }
        
        guard isAddStudentFormValid else {
            let errors = addStudentFormErrors
            showAlert(title: "Form Hatası", message: errors.joined(separator: "\n"))
            return
        }
        
        // Öğrenci numarası benzersizliği kontrolü
        if !isStudentNumberUnique(newStudentNumber.trimmed) {
            showAlert(title: "Tekrar Eden Numara", message: "Bu öğrenci numarası zaten kullanılıyor")
            return
        }
        
        isAddingStudent = true
        
        // Tam formatlanmış telefon numarası
        let fullPhoneNumber = getFormattedPhoneForSave()
        
        let newStudent = Student(
            name: newStudentName.trimmed,
            surname: newStudentSurname.trimmed,
            studentNumber: newStudentNumber.trimmed,
            phoneNumber: fullPhoneNumber
        )
        
        firebaseService.addStudent(newStudent)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isAddingStudent = false
                    
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Ekleme Hatası",
                            message: "Öğrenci eklenirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] studentId in
                    // Başarılı ekleme
                    self?.clearAddStudentForm()
                    self?.showAddStudentSheet = false
                    self?.loadStudents() // Listeyi yenile
                    
                    self?.showAlert(
                        title: "Başarılı",
                        message: "Öğrenci başarıyla eklendi"
                    )
                    
                    print("✅ Yeni öğrenci eklendi: \(studentId)")
                }
            )
            .store(in: &cancellables)
    }
    
    /// Öğrenci sil
    func deleteStudent(_ student: Student) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Silme işlemi için internet bağlantısı gereklidir")
            return
        }
        
        guard authService.hasPermission(.manageStudents) else {
            showAlert(title: "Yetki Hatası", message: "Öğrenci silme yetkiniz yok")
            return
        }
        
        guard let studentId = student.id else {
            showAlert(title: "Hata", message: "Öğrenci ID'si bulunamadı")
            return
        }
        
        // Öğrencinin aktif ödünç kitabı var mı kontrol et
        checkStudentBorrowsBeforeDelete(studentId: studentId, studentName: student.fullName)
    }
    
    /// Öğrencinin ödünç kitaplarını kontrol et (silme öncesi)
    private func checkStudentBorrowsBeforeDelete(studentId: String, studentName: String) {
        firebaseService.fetchStudentActiveBorrowedBooks(studentId: studentId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Kontrol Hatası",
                            message: "Ödünç kitap kontrolü yapılamadı: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] borrowedBooks in
                    if borrowedBooks.isEmpty {
                        // Aktif ödünç kitap yok, güvenle silebiliriz
                        self?.performDeleteStudent(studentId: studentId)
                    } else {
                        // Aktif ödünç kitaplar var, silemeyiz
                        self?.showAlert(
                            title: "Silme Engellendi",
                            message: "\(studentName) öğrencisinin \(borrowedBooks.count) adet ödünç kitabı bulunmaktadır. Önce tüm kitapları iade etmesi gerekir."
                        )
                    }
                }
            )
            .store(in: &cancellables)
    }
    
    /// Öğrenci silme işlemini gerçekleştir
    func performDeleteStudent(studentId: String) {
        firebaseService.deleteStudent(id: studentId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Silme Hatası",
                            message: "Öğrenci silinirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    // Başarılı silme
                    self?.loadStudents() // Listeyi yenile
                    self?.showAlert(
                        title: "Başarılı",
                        message: "Öğrenci başarıyla silindi"
                    )
                    
                    print("✅ Öğrenci silindi: \(studentId)")
                }
            )
            .store(in: &cancellables)
    }
    
    /// Öğrenci güncelle
    func updateStudent(_ student: Student) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Güncelleme için internet bağlantısı gereklidir")
            return
        }
        
        guard authService.hasPermission(.manageStudents) else {
            showAlert(title: "Yetki Hatası", message: "Öğrenci güncelleme yetkiniz yok")
            return
        }
        
        firebaseService.updateStudent(student)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.showAlert(
                            title: "Güncelleme Hatası",
                            message: "Öğrenci güncellenirken hata oluştu: \(error.localizedDescription)"
                        )
                    }
                },
                receiveValue: { [weak self] _ in
                    self?.loadStudents() // Listeyi yenile
                    self?.showAlert(
                        title: "Başarılı",
                        message: "Öğrenci bilgileri güncellendi"
                    )
                }
            )
            .store(in: &cancellables)
    }
}

// MARK: - Form Management
extension StudentListViewModel {
    
    /// Yeni öğrenci formunu aç
    func openAddStudentForm() {
        clearAddStudentForm()
        showAddStudentSheet = true
    }
    
    /// Yeni öğrenci formunu temizle
    func clearAddStudentForm() {
        newStudentName = ""
        newStudentSurname = ""
        newStudentNumber = ""
        newStudentPhoneNumber = ""
    }
    
    /// Form validasyon hatalarını al
    var addStudentFormErrors: [String] {
        var errors: [String] = []
        
        if newStudentName.trimmed.isEmpty {
            errors.append("Öğrenci adı boş olamaz")
        } else if newStudentName.trimmed.count < 2 {
            errors.append("Öğrenci adı en az 2 karakter olmalıdır")
        }
        
        if newStudentSurname.trimmed.isEmpty {
            errors.append("Öğrenci soyadı boş olamaz")
        } else if newStudentSurname.trimmed.count < 2 {
            errors.append("Öğrenci soyadı en az 2 karakter olmalıdır")
        }
        
        if newStudentNumber.trimmed.isEmpty {
            errors.append("Öğrenci numarası boş olamaz")
        } else if newStudentNumber.trimmed.count < 8 {
            errors.append("Öğrenci numarası 8 haneli olmalıdır (şu an: \(newStudentNumber.trimmed.count) hane)")
        } else if newStudentNumber.trimmed.count > 8 {
            errors.append("Öğrenci numarası en fazla 8 hane olabilir")
        } else if !isStudentNumberUnique(newStudentNumber.trimmed) {
            errors.append("Bu öğrenci numarası zaten kullanılıyor")
        }
        
        if newStudentPhoneNumber.trimmed.isEmpty {
            errors.append("Telefon numarası boş olamaz")
        } else if !validatePhoneNumber(newStudentPhoneNumber) {
            errors.append("Geçerli bir cep telefonu numarası giriniz (5XX XXX XXXX)")
        }
        
        return errors
    }
    
    /// Öğrenci numarası input'unu formatla (maksimum 8 hane)
    func formatStudentNumberInput(_ input: String) {
        // Sadece rakamları al
        let digits = input.filter { $0.isNumber }
        
        // Maksimum 8 rakam
        let limitedDigits = String(digits.prefix(8))
        
        // Sadece değişiklik varsa güncelle
        if limitedDigits != input {
            DispatchQueue.main.async { [weak self] in
                self?.newStudentNumber = limitedDigits
            }
        }
    }
    
    /// Telefon numarası input'unu formatla (onChange için)
    func formatPhoneNumberInput(_ input: String) {
        // Sadece rakamları al
        let digits = input.filter { $0.isNumber }
        
        // Maksimum 10 rakam
        let limitedDigits = String(digits.prefix(10))
        
        // Boşsa direkt temizle
        if limitedDigits.isEmpty {
            DispatchQueue.main.async { [weak self] in
                self?.newStudentPhoneNumber = ""
            }
            return
        }
        
        // Format uygula
        let formatted = formatPhoneNumberDisplay(limitedDigits)
        
        // Sonsuz döngüyü engellemek için sadece değişiklilik olduğnda
        if formatted != input {
            DispatchQueue.main.async { [weak self] in
                self?.newStudentPhoneNumber = formatted
            }
        }
    }
    
    
    /// Telefon numarası görüntüleme formatı
    private func formatPhoneNumberDisplay(_ digits: String) -> String {
        guard !digits.isEmpty else { return "" }
        
        var result = ""
        
        // 5XX XXX XXXX formatı
        for (index, digit) in digits.enumerated() {
            if index == 3 || index == 6 {
                result += " "
            }
            result.append(digit)
        }
        
        return result
    }
    
    /// Telefon numarası validasyonu
    func validatePhoneNumber(_ phone: String) -> Bool {
        let digits = phone.filter { $0.isNumber }
        
        // 10 rakam olmalı ve 5 ile başlamalı
        return digits.count == 10 && digits.hasPrefix("5")
    }
    
    /// Tam telefon numarası formatı (kaydetmek için)
    func getFormattedPhoneForSave() -> String {
        let digits = newStudentPhoneNumber.filter { $0.isNumber }
        
        guard digits.count == 10 else {
            return newStudentPhoneNumber
        }
        
        // +90 5XX XXX XXXX formatı
        return "+90 \(formatPhoneNumberDisplay(digits))"
    }
}

// MARK: - Student Search & Validation
extension StudentListViewModel {
    
    /// Öğrenci numarası benzersiz mi kontrol et
    func isStudentNumberUnique(_ studentNumber: String, excluding studentId: String? = nil) -> Bool {
        return !students.contains { student in
            student.studentNumber == studentNumber && student.id != studentId
        }
    }
    
    /// Öğrenci ara (numara ile)
    func findStudent(by studentNumber: String, completion: @escaping (Student?) -> Void) {
        guard networkManager.isOnline else {
            showAlert(title: "Bağlantı Hatası", message: "Öğrenci arama için internet bağlantısı gereklidir")
            completion(nil)
            return
        }
        
        firebaseService.findStudent(by: studentNumber)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completionResult in
                    if case .failure(let error) = completionResult {
                        self?.showAlert(
                            title: "Arama Hatası",
                            message: "Öğrenci arama sırasında hata oluştu: \(error.localizedDescription)"
                        )
                        completion(nil)
                    }
                },
                receiveValue: { student in
                    completion(student)
                }
            )
            .store(in: &cancellables)
    }
    
    /// Öğrencinin ödünç kitap sayısını al
    func getStudentBorrowCount(_ studentId: String, completion: @escaping (Int) -> Void) {
        firebaseService.fetchStudentActiveBorrowedBooks(studentId: studentId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { receivedCompletion in
                    if case .failure(_) = receivedCompletion {
                        completion(0) // Hata durumunda 0 döndür
                    }
                },
                receiveValue: { borrowedBooks in
                    completion(borrowedBooks.count)
                }
            )
            .store(in: &cancellables)
    }
}

// MARK: - Helper Methods
extension StudentListViewModel {
    
    /// Alert göster
    private func showAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
    
    /// Loading durumunu kontrol et
    var showLoadingIndicator: Bool {
        return isLoading || loadingState.isLoading
    }
    
    /// Empty state göster mi?
    var showEmptyState: Bool {
        return !isLoading && filteredStudents.isEmpty && loadingState != .loading
    }
    
    /// Empty state mesajı
    var emptyStateMessage: String {
        if !searchText.isEmpty {
            return "Arama kriterlerinize uygun öğrenci bulunamadı"
        } else if students.isEmpty {
            return "Henüz öğrenci eklenmemiş"
        } else {
            return "Öğrenci bulunamadı"
        }
    }
    
    /// Öğrenci istatistikleri
    var statisticsText: String {
        let totalCount = students.count
        let filteredCount = filteredStudents.count
        
        if searchText.isEmpty {
            return "Toplam \(totalCount) öğrenci"
        } else {
            return "\(filteredCount)/\(totalCount) öğrenci gösteriliyor"
        }
    }
}

// MARK: - Export/Import
extension StudentListViewModel {
    
    /// Öğrenci listesini CSV olarak export et
    func exportStudentsToCSV() -> String {
        var csvContent = "Ad,Soyad,Öğrenci Numarası,Telefon\n"
        
        for student in students {
            let line = "\(student.name),\(student.surname),\(student.studentNumber),\(student.phoneNumber)\n"
            csvContent += line
        }
        
        return csvContent
    }
    
    /// Export işlemini başlat
    func exportStudents() {
        let csvString = exportStudentsToCSV()
        let fileName = "Ogrenciler_Export_\(Int(Date().timeIntervalSince1970)).csv"
        
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let fileURL = tempDirectoryURL.appendingPathComponent(fileName)
        
        do {
            try csvString.write(to: fileURL, atomically: true, encoding: .utf8)
            
            let standardURL = fileURL.standardizedFileURL
            print("✅ Dosya oluşturuldu: \(standardURL.path)")
            
            // UI işlemlerini ana thread'de yapalım
            DispatchQueue.main.async {
                self.exportURL = fileURL
                self.showShareSheet = true
            }
            
        } catch {
            print("❌ Dosya yazma hatası: \(error.localizedDescription)")
            showAlert(title: "Hata", message: "Dosya oluşturulamadı")
        }
        
    }
}

// MARK: - Demo/Development Methods
#if DEBUG
extension StudentListViewModel {
    
    /// Demo verisi yükle
    func loadDemoData() {
        let demoStudents = [
            Student(name: "İsim1", surname: "Soyad1", studentNumber: "2022001", phoneNumber: "+90 555 111 1111 "),
            Student(name: "İsim2", surname: "Soyad2", studentNumber: "2022002", phoneNumber: "+90 555 222 2222"),
            Student(name: "İsim3", surname: "Soyad3", studentNumber: "2022003", phoneNumber: "+90 555 333 3333"),
            Student(name: "İsim4", surname: "Soyad4", studentNumber: "2022004", phoneNumber: "+90 555 444 4444")
        ]
        
        self.students = demoStudents
        self.filterStudents()
        self.loadingState = .success
    }
    
    /// Demo form verisi doldur
    func fillDemoForm() {
        newStudentName = "Demo"
        newStudentSurname = "Öğrenci"
        newStudentNumber = "2024001"
        newStudentPhoneNumber = "+90 555 000 0000"
    }
}
#endif
