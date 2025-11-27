import SwiftUI

// MARK: - SplashView
struct SplashView: View {
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0.0
    @State private var textOpacity: Double = 0.0
    @State private var progressOpacity: Double = 0.0
    @State private var isAnimating = false
    
    // Logo kontrolü
    private var hasLogo: Bool {
        UIImage(named: "ankara_university_logo") != nil
    }
    
    var body: some View {
        ZStack {
            // Arka plan gradient
            backgroundGradient
            
            // Dekoratif elementler
            decorativeElements
            
            VStack(spacing: 32) {
                // Logo
                logoSection
                
                // Başlık
                titleSection
                
                // Loading
                loadingSection
            }
        }
        .onAppear {
            startAnimationSequence()
        }
    }
    
    // MARK: - Background
    private var backgroundGradient: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                Color.ankaraBlue,
                Color.ankaraLightBlue
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
    
    // MARK: - Decorative Elements
    private var decorativeElements: some View {
        ZStack {
            // Sol üst
            Circle()
                .fill(Color.white.opacity(0.06))
                .frame(width: 220, height: 220)
                .offset(x: -80, y: -220)
                .blur(radius: 25)
            
            // Sağ alt
            Circle()
                .fill(Color.ankaraGold.opacity(0.08))
                .frame(width: 280, height: 280)
                .offset(x: 140, y: 320)
                .blur(radius: 35)
        }
    }
    
    // MARK: - Logo Section
    private var logoSection: some View {
        ZStack {
            // Arka plan halkaları
            Circle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 160, height: 160)
            
            Circle()
                .stroke(Color.white.opacity(0.25), lineWidth: 2.5)
                .frame(width: 140, height: 140)
            
            Circle()
                .stroke(Color.ankaraGold.opacity(0.35), lineWidth: 1.5)
                .frame(width: 125, height: 125)
            
            // Logo veya fallback
            Group {
                if hasLogo {
                    Image("ankara_university_logo")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 105, height: 105)
                } else {
                    // Fallback icon
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 58))
                        .foregroundColor(.white)
                }
            }
            .scaleEffect(logoScale)
            .opacity(logoOpacity)
            .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 6)
        }
        .scaleEffect(isAnimating ? 1.05 : 1.0)
        .animation(
            Animation.easeInOut(duration: 1.8).repeatForever(autoreverses: true),
            value: isAnimating
        )
    }
    
    // MARK: - Title Section
    private var titleSection: some View {
        VStack(spacing: 16) {
            Text("Ankara Üniversitesi")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .opacity(textOpacity)
                .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 3)
            
            VStack(spacing: 6) {
                Text("Kütüphane")
                    .font(.system(size: 20, weight: .medium, design: .rounded))
                Text("Yönetim Sistemi")
                    .font(.system(size: 20, weight: .medium, design: .rounded))
            }
            .foregroundColor(.white.opacity(0.95))
            .opacity(textOpacity)
            .shadow(color: .black.opacity(0.15), radius: 3, x: 0, y: 2)
        }
    }
    
    // MARK: - Loading Section
    private var loadingSection: some View {
        VStack(spacing: 18) {
            // Custom loading
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.25), lineWidth: 3)
                    .frame(width: 44, height: 44)
                
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.4)
            }
            
            Text("Sistem yükleniyor...")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.white.opacity(0.85))
        }
        .opacity(progressOpacity)
        .padding(.top, 28)
    }
    
    // MARK: - Animation Sequence
    private func startAnimationSequence() {
        // 1. Logo (0.75s)
        withAnimation(.spring(response: 0.75, dampingFraction: 0.68)) {
            logoOpacity = 1.0
            logoScale = 1.0
        }
        
        // 2. Text (0.35s sonra)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            withAnimation(.easeOut(duration: 0.65)) {
                textOpacity = 1.0
            }
        }
        
        // 3. Progress (0.75s sonra)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
            withAnimation(.easeIn(duration: 0.5)) {
                progressOpacity = 1.0
            }
        }
        
        // 4. Pulse (0.9s sonra)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            isAnimating = true
        }
    }
}

// MARK: - Previews
#Preview("Splash - Logo") {
    SplashView()
}

#Preview("Splash - Dark Mode") {
    SplashView()
        .preferredColorScheme(.dark)
}
