//
//  AddStudentView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 8.10.2025.
//

import SwiftUI

// MARK: - AddStudentView
// Yeni öğrenci ekleme ekranı
struct AddStudentView: View {
    
    // MARK: - Properties
    @ObservedObject var viewModel: StudentListViewModel
    @Environment(\.dismiss) var dismiss
    @FocusState private var focusedField: StudentField?
    @State private var showingValidationHelp = false
    
    // MARK: - Body
    var body: some View {
        NavigationView {
            
            Form {
                
                // Öğrenci Bilgileri
                personalInfoSection
                
                // İletişim Bilgileri
                contactInfoSection
                
                // Validasyon Hataları
                if !viewModel.addStudentFormErrors.isEmpty {
                    validationErrorsSection
                }
                
                // Önizleme
                previewSection
                
                // Yardım ve İpuçları
                helpSection
            }
            .scrollContentBackground(.hidden)
            .background(.clear)
            .ankaraBackground()
            .navigationTitle("Yeni Öğrenci")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kaydet") {
                        addStudent()
                    }
                    .disabled(!viewModel.isAddStudentFormValid || viewModel.isAddingStudent)
                }
                
                ToolbarItem(placement: .keyboard) {
                    keyboardToolbar
                }
            }
            .disabled(viewModel.isAddingStudent)
            .overlay(
                Group {
                    if viewModel.isAddingStudent {
                        LoadingOverlayView(message: "Öğrenci kaydediliyor...")
                    }
                }
            )
            .sheet(isPresented: $showingValidationHelp) {
                ValidationHelpView()
            }
            
        }
        .onAppear {
            // İlk alana odaklan
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                focusedField = .name
            }
        }
    }
    
    // MARK: - Personal Info Section
    private var personalInfoSection: some View {
        Section(
            header: Text("Kişisel Bilgiler")
                .font(.subheadline)
                .fontWeight(.semibold)
                .padding(.top , 8)
            ,
            footer: Text("* ile işaretli alanlar zorunludur")
        ) {
            // Ad
            HStack {
                Text("Ad *")
                    .frame(width: 80, alignment: .leading)
                
                TextField("Öğrenci adı", text: $viewModel.newStudentName)
                    .focused($focusedField, equals: .name)
                    .autocapitalization(.words)
                    .disableAutocorrection(false)
                    .onSubmit {
                        focusedField = .surname
                    }
                
                if !viewModel.newStudentName.isEmpty {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.ankaraSuccess)
                        .font(.caption)
                }
            }
            
            // Soyad
            HStack {
                Text("Soyad *")
                    .frame(width: 80, alignment: .leading)
                
                TextField("Öğrenci soyadı", text: $viewModel.newStudentSurname)
                    .focused($focusedField, equals: .surname)
                    .autocapitalization(.words)
                    .disableAutocorrection(false)
                    .onSubmit {
                        focusedField = .studentNumber
                    }
                
                if !viewModel.newStudentSurname.isEmpty {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.ankaraSuccess)
                        .font(.caption)
                }
            }
        }.listRowBackground(Color(UIColor.systemGray5))
    }
    
    // MARK: - Contact Info Section
    private var contactInfoSection: some View {
        Section(
            header: Text("Kayıt Bilgileri")
                .font(.subheadline)
                .fontWeight(.semibold)
                .padding(.top , 8)
            ,
            footer: Text("Öğrenci numarası benzersiz olmalıdır")
        ) {
            // Öğrenci Numarası
            HStack {
                Text("Numara *")
                    .frame(width: 80, alignment: .leading)
                
                TextField("22291001", text: $viewModel.newStudentNumber)
                    .focused($focusedField, equals: .studentNumber)
                    .keyboardType(.numberPad)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .onSubmit {
                        focusedField = .phoneNumber
                    }
                    .onChange(of: viewModel.newStudentNumber) { oldValue ,newValue in
                        
                        // Maksimum 8 hane kontrolü
                        viewModel.formatStudentNumberInput(newValue)
                    }
                
                if isStudentNumberValid {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.ankaraSuccess)
                        .font(.caption)
                } else if !viewModel.newStudentNumber.isEmpty {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.ankaraDanger)
                        .font(.caption)
                }
            }
            
            // Telefon Numarası
            HStack {
                Text("Telefon *")
                    .frame(width: 80, alignment: .leading)
                
                TextField("555 123 4567", text: $viewModel.newStudentPhoneNumber)
                    .focused($focusedField, equals: .phoneNumber)
                    .keyboardType(.numberPad)
                    .onChange(of: viewModel.newStudentPhoneNumber) { oldValue,newValue in
                        
                        // Sadece formatlanmamış değişiklikte çalış
                        if oldValue != newValue {
                            viewModel.formatPhoneNumberInput(newValue)
                        }
                    }
                
                if isPhoneNumberValid {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.ankaraSuccess)
                        .font(.caption)
                } else if !viewModel.newStudentPhoneNumber.isEmpty {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.ankaraWarning)
                        .font(.caption)
                }
            }
        }.listRowBackground(Color(UIColor.systemGray5))
    }
    
    // MARK: - Validation Errors Section
    private var validationErrorsSection: some View {
        Section(
            header: HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.ankaraDanger)
                Text("Düzeltilmesi Gerekenler")
                    .foregroundColor(.ankaraDanger)
                
            }
        ) {
            ForEach(viewModel.addStudentFormErrors, id: \.self) { error in
                Label(error, systemImage: "xmark.circle")
                    .foregroundColor(.ankaraDanger)
                    .font(.caption)
            }
        }.listRowBackground(Color(UIColor.systemGray5))
    }
    
    // MARK: - Preview Section
    private var previewSection: some View {
        Section(header: Text("Önizleme")
            .font(.subheadline)
            .fontWeight(.semibold)
            .padding(.top , 8)
        ) {
            VStack(alignment: .leading, spacing: 12) {
                // Profil görünümü
                HStack {
                    ZStack {
                        Circle()
                            .fill(Color.ankaraSuccess.opacity(0.1))
                            .frame(width: 60, height: 60)
                        
                        Text(viewModel.newStudentName.isEmpty ? "?" : viewModel.newStudentName.prefix(1).uppercased())
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.ankaraSuccess)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        if !viewModel.newStudentName.isEmpty || !viewModel.newStudentSurname.isEmpty {
                            Text("\(viewModel.newStudentName) \(viewModel.newStudentSurname)")
                                .font(.headline)
                                .fontWeight(.bold)
                        } else {
                            Text("Öğrenci Adı Soyadı")
                                .font(.headline)
                                .foregroundColor(.secondary)
                                .italic()
                        }
                        
                        if !viewModel.newStudentNumber.isEmpty {
                            Text("No: \(viewModel.newStudentNumber)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        
                        if !viewModel.newStudentPhoneNumber.isEmpty {
                            Text("Tel: \(viewModel.getFormattedPhoneForSave())")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                }
                
                // Durum göstergesi
                HStack {
                    if viewModel.isAddStudentFormValid {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(.ankaraSuccess)
                        Text("Kaydetmeye hazır")
                            .font(.caption)
                            .foregroundColor(.ankaraSuccess)
                    } else {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.ankaraWarning)
                        Text("Eksik bilgiler var")
                            .font(.caption)
                            .foregroundColor(.ankaraWarning)
                    }
                    
                    Spacer()
                }
            }
            .padding(.vertical, 8)
        }.listRowBackground(Color(UIColor.systemGray5))
    }
    
    // MARK: - Help Section
    private var helpSection: some View {
        Section {
            Button(action: { showingValidationHelp = true }) {
                HStack {
                    Image(systemName: "questionmark.circle")
                        .foregroundColor(.ankaraLightBlue)
                    
                    Text("Öğrenci ekleme kuralları")
                        .font(.subheadline)
                        .foregroundColor(.ankaraLightBlue)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .foregroundColor(.gray)
                        .font(.caption)
                }
            }
        }.listRowBackground(Color(UIColor.systemGray5))
    }
    
    // MARK: - Keyboard Toolbar
    private var keyboardToolbar: some View {
        HStack {
            Button("Önceki") {
                focusPreviousField()
            }
            .disabled(focusedField == .name)
            
            Spacer()
            
            Button("Sonraki") {
                focusNextField()
            }
            .disabled(focusedField == .phoneNumber)
            
            Spacer()
            
            Button("Tamamla") {
                focusedField = nil
            }
        }
    }
    
    // MARK: - Computed Properties
    private var isStudentNumberValid: Bool {
        let number = viewModel.newStudentNumber.trimmed
        return number.count == 8 &&
        viewModel.isStudentNumberUnique(number)
    }
    
    private var isPhoneNumberValid: Bool {
        return viewModel.validatePhoneNumber(viewModel.newStudentPhoneNumber)
    }
    
    
    // MARK: - Methods
    
    private func addStudent() {
        // Keyboard'ı kapat
        focusedField = nil
        
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),to: nil, from: nil, for: nil)
        
        // Form validasyonunu kontrol et
        guard viewModel.isAddStudentFormValid else {
            return
        }
        
        // Öğrenci ekle
        viewModel.addNewStudent()
    }
    
    private func focusNextField() {
        switch focusedField {
        case .name:
            focusedField = .surname
        case .surname:
            focusedField = .studentNumber
        case .studentNumber:
            focusedField = .phoneNumber
        case .phoneNumber:
            focusedField = nil
        case .none:
            break
        }
    }
    
    private func focusPreviousField() {
        switch focusedField {
        case .name:
            break
        case .surname:
            focusedField = .name
        case .studentNumber:
            focusedField = .surname
        case .phoneNumber:
            focusedField = .studentNumber
        case .none:
            break
        }
    }
}

// MARK: - Supporting Types
enum StudentField: Hashable {
    case name
    case surname
    case studentNumber
    case phoneNumber
}

// MARK: - ValidationHelpView
struct ValidationHelpView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                Section("Genel Kurallar") {
                    HelpRowView(
                        icon: "person.fill",
                        title: "Ad ve Soyad",
                        description: "En az 2 karakter olmalı, Türkçe karakterler desteklenir"
                    )
                    
                    HelpRowView(
                        icon: "number",
                        title: "Öğrenci Numarası",
                        description: "Tam 8 haneli, sadece rakam içermeli, benzersiz olmalı"
                    )
                    
                    HelpRowView(
                        icon: "phone",
                        title: "Telefon Numarası",
                        description: "Geçerli Türkiye telefon formatı (+90 5XX XXX XXXX)"
                    )
                }
                
                Section("Örnekler") {
                    HelpRowView(
                        icon: "checkmark.circle.fill",
                        iconColor: .ankaraSuccess,
                        title: "Doğru Öğrenci No",
                        description: "22291014, 23290001"
                    )
                    
                    HelpRowView(
                        icon: "xmark.circle.fill",
                        iconColor: .ankaraDanger,
                        title: "Yanlış Öğrenci No",
                        description: "123 (çok kısa), 123456789 (çok uzun), 22AB1234 (harf içeriyor)"
                    )
                    
                    HelpRowView(
                        icon: "checkmark.circle.fill",
                        iconColor: .ankaraSuccess,
                        title: "Doğru Telefon",
                        description: "555 123 4567"
                    )
                    
                    HelpRowView(
                        icon: "xmark.circle.fill",
                        iconColor: .ankaraDanger,
                        title: "Yanlış Telefon",
                        description: "123 456 78 , 612 345 6789"
                    )
                }
                
                
                
                Section("İpuçları") {
                    HelpRowView(
                        icon: "lightbulb.fill",
                        iconColor: .yellow,
                        title: "Otomatik Format",
                        description: "Telefon numaraları otomatik olarak formatlanır"
                    )
                    
                    HelpRowView(
                        icon: "arrow.clockwise",
                        iconColor: .ankaraLightBlue,
                        title: "Benzersizlik Kontrolü",
                        description: "Öğrenci numarası girerken anlık kontrol yapılır"
                    )
                }
            }
            .navigationTitle("Yardım")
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
}

// MARK: - HelpRowView
struct HelpRowView: View {
    let icon: String
    var iconColor: Color = .ankaraLightBlue
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(iconColor)
                .frame(width: 20)
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Preview
struct AddStudentView_Previews: PreviewProvider {
    static var previews: some View {
        AddStudentView(viewModel: StudentListViewModel())
    }
}
