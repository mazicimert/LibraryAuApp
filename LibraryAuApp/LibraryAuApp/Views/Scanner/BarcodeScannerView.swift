//
//  BarcodeScannerView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 2.11.2025.
//

import SwiftUI
import AVFoundation

// MARK: - BarcodeScannerView
// AVFoundation ile barkod okuma ekranı
struct BarcodeScannerView: View {
    
    // MARK: - Properties
    let onBarcodeScanned: (String) -> Void
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = BarcodeScannerViewModel()
    @State private var showManualEntry = false
    @State private var manualBarcode = ""
    
    // MARK: - Body
    var body: some View {
        ZStack {
            // Kamera önizleme
            CameraPreviewView(session: viewModel.captureSession)
                .ignoresSafeArea()
            
            // Overlay UI
            VStack {
                // Üst toolbar
                topToolbar
                
                Spacer()
                
                // Tarama alanı
                scanningAreaOverlay
                
                Spacer()
                
                // Alt kontroller
                bottomControls
            }
            .background(Color.black.opacity(0.3))
        }
        .navigationBarHidden(true)
        .statusBarHidden()
        .onAppear {
            viewModel.startScanning { barcode in
                onBarcodeScanned(barcode)
                dismiss()
            }
        }
        .onDisappear {
            viewModel.stopScanning()
        }
        .alert("Kamera İzni", isPresented: $viewModel.showPermissionAlert) {
            Button("Ayarlara Git") {
                viewModel.openAppSettings()
            }
            Button("İptal", role: .cancel) {
                dismiss()
            }
        } message: {
            Text("Barkod okumak için kamera iznine ihtiyaç var. Lütfen ayarlardan kamera erişimini açın.")
        }
        .alert("Hata", isPresented: $viewModel.showErrorAlert) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage)
        }
        .sheet(isPresented: $showManualEntry) {
            ManualBarcodeEntryView(
                barcode: $manualBarcode,
                onSubmit: { barcode in
                    onBarcodeScanned(barcode)
                    dismiss()
                }
            )
        }
    }
    
    // MARK: - Top Toolbar
    private var topToolbar: some View {
        HStack {
            // Kapatma butonu
            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
                    .font(.title2)
                    .foregroundColor(.white)
                    .padding(12)
                    .background(Color.black.opacity(0.6))
                    .clipShape(Circle())
            }
            
            Spacer()
            
            // Flaş butonu
            Button(action: viewModel.toggleFlash) {
                Image(systemName: viewModel.isFlashOn ? "bolt.fill" : "bolt")
                    .font(.title2)
                    .foregroundColor(viewModel.isFlashOn ? .yellow : .white)
                    .padding(12)
                    .background(Color.black.opacity(0.6))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }
    
    // MARK: - Scanning Area Overlay
    private var scanningAreaOverlay: some View {
        VStack(spacing: 20) {
            // Başlık
            Text("Barkodu çerçeve içine hizalayın")
                .font(.headline)
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            // Tarama çerçevesi
            ZStack {
                Rectangle()
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: 280, height: 180)
                
                // Köşe işaretleri
                VStack {
                    HStack {
                        CornerMarker(position: .topLeft)
                        Spacer()
                        CornerMarker(position: .topRight)
                    }
                    Spacer()
                    HStack {
                        CornerMarker(position: .bottomLeft)
                        Spacer()
                        CornerMarker(position: .bottomRight)
                    }
                }
                .frame(width: 280, height: 180)
                
                // Tarama çizgisi animasyonu
                if viewModel.isScanning {
                    ScanningLineView()
                        .frame(width: 280, height: 180)
                }
            }
            
            // Durum mesajı
            Text(viewModel.statusMessage)
                .font(.subheadline)
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }
    
    // MARK: - Bottom Controls
    private var bottomControls: some View {
        VStack(spacing: 16) {
            // Manuel giriş butonu
            Button(action: { showManualEntry = true }) {
                HStack {
                    Image(systemName: "keyboard")
                    Text("Manuel Giriş")
                }
                .font(.headline)
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Color.blue.opacity(0.8))
                .cornerRadius(25)
            }
            
            // Desteklenen formatlar
            Text("Desteklenen: ISBN, LIB, QR Code")
                .font(.caption)
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(.bottom, 40)
    }
}

// MARK: - BarcodeScannerViewModel
@MainActor
class BarcodeScannerViewModel: NSObject, ObservableObject {
    
    // MARK: - Published Properties
    @Published var isScanning = false
    @Published var isFlashOn = false
    @Published var statusMessage = "Kamera başlatılıyor..."
    @Published var showPermissionAlert = false
    @Published var showErrorAlert = false
    @Published var errorMessage = ""
    private var lastScannedBarcode: String?
    private var lastScanTime: Date?
    private let scanCooldown: TimeInterval = 2.0 // 2 saniye bekleme süresi
    private var hasScannedSuccessfully = false // Bir kez başarılı tarama yapıldı mı?
    
    
    // MARK: - Properties
    nonisolated let captureSession = AVCaptureSession()
    private var onBarcodeScanned: ((String) -> Void)?
    
    // MARK: - Camera Setup
    func startScanning(onBarcodeScanned: @escaping (String) -> Void) {
        self.onBarcodeScanned = onBarcodeScanned
        
        // Reset throttling değişkenleri
        self.lastScannedBarcode = nil
        self.lastScanTime = nil
        self.hasScannedSuccessfully = false
        
        print("🎥 Tarama başlatılıyor...")
        
        // İzin kontrolü
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.setupCamera()
                    } else {
                        self?.showPermissionAlert = true
                    }
                }
            }
        case .denied, .restricted:
            showPermissionAlert = true
        @unknown default:
            showPermissionAlert = true
        }
    }
    
    private func setupCamera() {
        print("🎥 setupCamera başladı")
        
        guard let videoCaptureDevice = AVCaptureDevice.default(for: .video) else {
            print("❌ Kamera bulunamadı")
            showError("Kamera bulunamadı")
            return
        }
        
        print("✅ Kamera bulundu: \(videoCaptureDevice.localizedName)")
        
        do {
            let videoInput = try AVCaptureDeviceInput(device: videoCaptureDevice)
            print("✅ Video input oluşturuldu")
            
            captureSession.beginConfiguration()
            
            if captureSession.canAddInput(videoInput) {
                captureSession.addInput(videoInput)
                print("✅ Input eklendi")
            } else {
                print("❌ Input eklenemedi")
                captureSession.commitConfiguration()
                showError("Kamera girişi eklenemedi")
                return
            }
            
            let metadataOutput = AVCaptureMetadataOutput()
            
            if captureSession.canAddOutput(metadataOutput) {
                captureSession.addOutput(metadataOutput)
                print("✅ Output eklendi")
                
                metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
                metadataOutput.metadataObjectTypes = [
                    .ean8, .ean13, .pdf417, .qr, .code128, .code39, .code93,
                    .upce, .aztec, .interleaved2of5, .itf14, .dataMatrix
                ]
                print("✅ Metadata tipleri ayarlandı")
            } else {
                print("❌ Output eklenemedi")
                captureSession.commitConfiguration()
                showError("Metadata çıkışı eklenemedi")
                return
            }
            
            captureSession.commitConfiguration()
            print("✅ Configuration tamamlandı")
            
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self = self else { return }
                print("🎬 Session başlatılıyor...")
                self.captureSession.startRunning()
                print("✅ Session başladı: \(self.captureSession.isRunning)")
                
                DispatchQueue.main.async {
                    self.isScanning = true
                    self.statusMessage = "Barkodu taramaya hazır"
                }
            }
            
        } catch {
            print("❌ Hata: \(error.localizedDescription)")
            showError("Kamera başlatılamadı: \(error.localizedDescription)")
        }
    }
    
    func stopScanning() {
        
        if captureSession.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self = self else { return }
                self.captureSession.stopRunning()
                print("🛑 Kamera durduruldu")
                
                DispatchQueue.main.async {
                    self.isScanning = false
                }
            }
        }
    }
    
    // MARK: - Flash Control
    func toggleFlash() {
        guard let device = AVCaptureDevice.default(for: .video) else { return }
        
        if device.hasTorch {
            do {
                try device.lockForConfiguration()
                
                if isFlashOn {
                    device.torchMode = .off
                    isFlashOn = false
                } else {
                    try device.setTorchModeOn(level: 1.0)
                    isFlashOn = true
                }
                
                device.unlockForConfiguration()
            } catch {
                showError("Flaş kontrolü başarısız")
            }
        }
    }
    
    // MARK: - Helper Methods
    func openAppSettings() {
        if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsUrl)
        }
    }
    
    private func showError(_ message: String) {
        errorMessage = message
        showErrorAlert = true
    }
}

// MARK: - AVCaptureMetadataOutputObjectsDelegate
extension BarcodeScannerViewModel: AVCaptureMetadataOutputObjectsDelegate {
    
    nonisolated func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        
        guard let metadataObject = metadataObjects.first else { return }
        guard let readableObject = metadataObject as? AVMetadataMachineReadableCodeObject else { return }
        guard let stringValue = readableObject.stringValue else { return }
        
        
        Task { @MainActor in
            // Eğer daha önce başarılı tarama yapıldıysa, tekrar tarama yapmaması için
            guard !hasScannedSuccessfully else { return }
            
            // Aynı barkod tekrar okunuyorsa ve cooldown süresi dolmadıysa, işlemi atla
            if let lastBarcode = lastScannedBarcode,
               let lastTime = lastScanTime,
               lastBarcode == stringValue,
               Date().timeIntervalSince(lastTime) < scanCooldown {
                return
            }
            
            // Barkod validasyonu
            if BarcodeGenerator.isValidBarcode(stringValue) {
                // Son taranan barkodu kaydet
                lastScannedBarcode = stringValue
                lastScanTime = Date()
                hasScannedSuccessfully = true // Başarılı tarama işareti
                
                // Taramayı durdur (tekrar okumayı engelle)
                stopScanning()
                
                // Haptic feedback
                let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
                impactFeedback.impactOccurred()
                
                // Ses efekti (TEK BİR KEZ)
                AudioServicesPlaySystemSound(SystemSoundID(1519)) // Kamera shutter sesi
                
                // Başarılı tarama
                statusMessage = "Barkod okundu: \(stringValue)"
                print("✅ Barkod başarıyla tarandı: \(stringValue)")
                
                // Callback'i çağır
                onBarcodeScanned?(stringValue)
                
            }else {
                // Geçersiz barkod - ama throttle uygula
                if lastScannedBarcode != stringValue ||
                    lastScanTime == nil ||
                    Date().timeIntervalSince(lastScanTime!) >= 1.0 {
                    
                    lastScannedBarcode = stringValue
                    lastScanTime = Date()
                    
                    statusMessage = "Geçersiz barkod formatı"
                    print("⚠️ Geçersiz barkod: \(stringValue)")
                    
                    // Hata haptic feedback (tek bir kez)
                    let notificationFeedback = UINotificationFeedbackGenerator()
                    notificationFeedback.notificationOccurred(.error)
                }
            }
        }
    }
}

// MARK: - CameraPreviewView
struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    
    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        return view
    }
    
    func updateUIView(_ uiView: PreviewView, context: Context) {
        // Frame otomatik güncellenir
    }
    
    // Custom UIView sınıfı
    class PreviewView: UIView {
        override class var layerClass: AnyClass {
            return AVCaptureVideoPreviewLayer.self
        }
        
        var videoPreviewLayer: AVCaptureVideoPreviewLayer {
            return layer as! AVCaptureVideoPreviewLayer
        }
        
        override init(frame: CGRect) {
            super.init(frame: frame)
            videoPreviewLayer.videoGravity = .resizeAspectFill
        }
        
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }
}

// MARK: - CornerMarker
struct CornerMarker: View {
    enum Position {
        case topLeft, topRight, bottomLeft, bottomRight
    }
    
    let position: Position
    
    var body: some View {
        ZStack {
            switch position {
            case .topLeft:
                VStack(alignment: .leading, spacing: 0) {
                    Rectangle()
                        .frame(width: 20, height: 3)
                    HStack(alignment: .top, spacing: 0) {
                        Rectangle()
                            .frame(width: 3, height: 20)
                        Spacer()
                    }
                }
            case .topRight:
                VStack(alignment: .trailing, spacing: 0) {
                    Rectangle()
                        .frame(width: 20, height: 3)
                    HStack(alignment: .top, spacing: 0) {
                        Spacer()
                        Rectangle()
                            .frame(width: 3, height: 20)
                    }
                }
            case .bottomLeft:
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .bottom, spacing: 0) {
                        Rectangle()
                            .frame(width: 3, height: 20)
                        Spacer()
                    }
                    Rectangle()
                        .frame(width: 20, height: 3)
                }
            case .bottomRight:
                VStack(alignment: .trailing, spacing: 0) {
                    HStack(alignment: .bottom, spacing: 0) {
                        Spacer()
                        Rectangle()
                            .frame(width: 3, height: 20)
                    }
                    Rectangle()
                        .frame(width: 20, height: 3)
                }
            }
        }
        .foregroundColor(.white)
    }
}

// MARK: - ScanningLineView
struct ScanningLineView: View {
    @State private var animationOffset: CGFloat = -90
    
    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color.clear,
                        Color.red,
                        Color.clear
                    ]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: 2)
            .offset(y: animationOffset)
            .onAppear {
                withAnimation(
                    Animation.easeInOut(duration: 2.0).repeatForever(autoreverses: true)
                ) {
                    animationOffset = 90
                }
            }
    }
}

// MARK: - ManualBarcodeEntryView
struct ManualBarcodeEntryView: View {
    @Binding var barcode: String
    let onSubmit: (String) -> Void
    @Environment(\.dismiss) var dismiss
    @FocusState private var isTextFieldFocused: Bool
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                
                // Başlık
                VStack(spacing: 8) {
                    Image(systemName: "keyboard")
                        .font(.system(size: 50))
                        .foregroundColor(.blue)
                    
                    Text("Manuel Barkod Girişi")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Barkod numarasını elle girebilirsiniz")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                
                // Barkod girişi
                VStack(alignment: .leading, spacing: 8) {
                    Text("Barkod")
                        .font(.headline)
                    
                    TextField("ISBN veya LIB barkodu", text: $barcode)
                        .focused($isTextFieldFocused)
                        .keyboardType(.numbersAndPunctuation)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .onSubmit {
                            submitBarcode()
                        }
                    
                    // Validasyon mesajı
                    if !barcode.isEmpty {
                        if BarcodeGenerator.isValidBarcode(barcode) {
                            Label("Geçerli barkod formatı", systemImage: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundColor(.green)
                        } else {
                            Label("Geçersiz barkod formatı", systemImage: "exclamationmark.circle.fill")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                }
                
                // Örnek barkodlar
                VStack(alignment: .leading, spacing: 12) {
                    Text("Örnek Formatlar:")
                        .font(.headline)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        ExampleBarcodeView(
                            format: "ISBN-13",
                            example: "978-605-9129-68-8",
                            description: "Standart kitap barkodu"
                        ) {
                            barcode = "978-605-9129-68-8"
                        }
                        
                        ExampleBarcodeView(
                            format: "LIB Format",
                            example: "LIB001001",
                            description: "Kütüphane kopya barkodu"
                        ) {
                            barcode = "LIB001001"
                        }
                    }
                }
                
                Spacer()
                
                // Gönder butonu
                Button(action: submitBarcode) {
                    Text("Onayla")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(isValidBarcode ? Color.blue : Color.gray)
                        .cornerRadius(10)
                }
                .disabled(!isValidBarcode)
            }
            .padding(24)
            .navigationTitle("Manuel Giriş")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            isTextFieldFocused = true
        }
    }
    
    private var isValidBarcode: Bool {
        return !barcode.isEmpty && BarcodeGenerator.isValidBarcode(barcode)
    }
    
    private func submitBarcode() {
        guard isValidBarcode else { return }
        onSubmit(barcode.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

// MARK: - ExampleBarcodeView
struct ExampleBarcodeView: View {
    let format: String
    let example: String
    let description: String
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(format)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Text(example)
                        .font(.caption).monospaced()
                        .foregroundColor(.blue)
                    
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "arrow.up.left.circle")
                    .foregroundColor(.blue)
            }
            .padding(12)
            .background(Color(.systemGray6))
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - BarcodeScannerSheet
// Diğer view'lardan kullanılabilir sheet wrapper
struct BarcodeScannerSheet: View {
    let onBarcodeScanned: (String) -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        BarcodeScannerView { barcode in
            onBarcodeScanned(barcode)
        }
    }
}

// MARK: - BarcodeValidationHelper
struct BarcodeValidationHelper {
    
    /// Barkod tipini tespit et
    static func detectBarcodeType(_ barcode: String) -> BarcodeType {
        if barcode.hasPrefix("LIB") && barcode.count == 9 {
            return .lib
        } else if barcode.count == 13 || barcode.count == 10 {
            return .isbn
        } else {
            return .isbn // Default
        }
    }
    
    /// Barkod önizleme formatı
    static func formatBarcodeForDisplay(_ barcode: String) -> String {
        let type = detectBarcodeType(barcode)
        
        switch type {
        case .isbn:
            // ISBN formatını düzenle (978-605-9129-68-8)
            if barcode.count == 13 && !barcode.contains("-") {
                let prefix = String(barcode.prefix(3))
                let group = String(barcode.dropFirst(3).prefix(1))
                let publisher = String(barcode.dropFirst(4).prefix(7))
                let item = String(barcode.dropFirst(11).prefix(1))
                let check = String(barcode.suffix(1))
                
                return "\(prefix)-\(group)-\(publisher)-\(item)-\(check)"
            }
            return barcode
            
        case .lib:
            // LIB formatını düzenle (LIB 001 001)
            if barcode.count == 9 && barcode.hasPrefix("LIB") {
                let bookId = String(barcode.dropFirst(3).prefix(3))
                let copyId = String(barcode.suffix(3))
                return "LIB \(bookId) \(copyId)"
            }
            return barcode
        }
    }
    
    /// Barkod açıklaması
    static func getBarcodeDescription(_ barcode: String) -> String {
        let type = detectBarcodeType(barcode)
        
        switch type {
        case .isbn:
            return "ISBN (Sadece Arama İçin Kullanılabilir)" // Kullanıcıyı uyarıyoruz
        case .lib:
            if let (bookId, copyNumber) = BarcodeGenerator.parseLIBBarcode(barcode) {
                return "Kütüphane Barkodu - Kitap #\(bookId), Kopya #\(copyNumber)"
            }
            return "Geçerli Kütüphane Barkodu"
        }
    }
}


// MARK: - Preview
struct BarcodeScannerView_Previews: PreviewProvider {
    static var previews: some View {
        BarcodeScannerView { barcode in
            print("Scanned: \(barcode)")
        }
    }
}
