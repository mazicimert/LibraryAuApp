//
//  LoadingView.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 18.09.2025.
//

import Foundation
import SwiftUI


// MARK: - LoadingView
// Genel yükleme ekranı
struct LoadingView: View {
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .ankaraLightBlue))
                    .scaleEffect(1.5)
                
                Text("Yükleniyor...")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }
        }
    }
}

#Preview {
    LoadingView()
}
