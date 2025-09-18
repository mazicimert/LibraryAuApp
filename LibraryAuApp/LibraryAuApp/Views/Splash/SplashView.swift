import SwiftUI

// MARK: - Ankara Üniversitesi Renk Paleti
extension Color {
    static let ankaraUniversityBlue = Color(red: 0.0, green: 0.3, blue: 0.6) // Koyu mavi
    static let ankaraUniversityLightBlue = Color(red: 0.2, green: 0.5, blue: 0.8) // Açık mavi
    static let ankaraUniversityGold = Color(red: 0.8, green: 0.6, blue: 0.0) // Altın sarısı
}

// MARK: - SplashView
// Ankara Üniversitesi gerçek logosu ile açılış ekranı
struct SplashView: View {
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0.0
    @State private var textOpacity: Double = 0.0
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            // Arka plan gradient - Ankara Üniversitesi renkleri
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.ankaraUniversityBlue,
                    Color.ankaraUniversityLightBlue.opacity(0.8)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Ankara Üniversitesi Logo
                ZStack {
                    // Logo arka plan çemberi
                    Circle()
                        .fill(Color.white.opacity(0.1))
                        .frame(width: 130, height: 130)
                        
                    
                    // Ana logo
                    Image("ankara_university_logo")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 120, height: 120) // Logo boyutu
                        .scaleEffect(logoScale)
                        .opacity(logoOpacity)
                        .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                }
                .scaleEffect(isAnimating ? 1.05 : 1.0)
                .animation(
                    Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                    value: isAnimating
                )
                
                // Başlık metinleri
                VStack(spacing: 12) {
                    Text("Ankara Üniversitesi")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .opacity(textOpacity)
                    
                    Text("Kütüphane Yönetim Sistemi")
                        .font(.title2)
                        .fontWeight(.medium)
                        .foregroundColor(.white.opacity(0.9))
                        .opacity(textOpacity)
                    
                
                }
                
                // Loading indicator
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.2)
                        .opacity(textOpacity)
                    
                    Text("Sistem yükleniyor...")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                        .opacity(textOpacity)
                }
                .padding(.top, 20)
            }
        }
        .onAppear {
            startAnimationSequence()
        }
    }
    
    // MARK: - Animation Sequence
    private func startAnimationSequence() {
        // Logo fade-in ve scale
        withAnimation(.easeOut(duration: 0.8)) {
            logoOpacity = 1.0
            logoScale = 1.0
        }
        
        // Metin animasyonları (logo sonrası)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeInOut(duration: 2.0)) {
                textOpacity = 1.0
            }
        }
        
        // Arka plan çember animasyonu başlat
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            isAnimating = true
        }
    }
}

// MARK: - Fallback View (Logo bulunamadığında)
// Logo dosyası bulunamadığında gösterilecek fallback
struct SplashViewFallback: View {
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.ankaraUniversityBlue,
                    Color.ankaraUniversityLightBlue.opacity(0.8)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Fallback logo - System icon
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.white)
                }
                .scaleEffect(isAnimating ? 1.1 : 1.0)
                .animation(
                    Animation.easeInOut(duration: 2.0).repeatForever(autoreverses: true),
                    value: isAnimating
                )
                
                VStack(spacing: 12) {
                    Text("Ankara Üniversitesi")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Kütüphane Yönetim Sistemi")
                        .font(.title2)
                        .fontWeight(.medium)
                        .foregroundColor(.white.opacity(0.9))
                }
                
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.2)
                    .padding(.top, 32)
            }
        }
        .onAppear {
            isAnimating = true
        }
    }
}

// MARK: - Previews
#Preview("Ankara University Logo") {
    SplashView()
}

#Preview("Fallback (Logo Yok)") {
    SplashViewFallback()
}
