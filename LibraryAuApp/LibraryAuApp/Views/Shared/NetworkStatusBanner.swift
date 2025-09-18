//
//  NetworkStatusBanner.swift
//  LibraryAuApp
//
//  Created by Mehmet Mert Mazıcı on 18.09.2025.
//

import Foundation
import SwiftUI


// MARK: - NetworkStatusBanner
// Ağ durumu gösterge banner'ı
struct NetworkStatusBanner: View {
    @EnvironmentObject var networkManager: NetworkManager
    @State private var showBanner = false
    
    var body: some View {
        VStack {
            if !networkManager.isOnline && showBanner {
                HStack {
                    Image(systemName: "wifi.slash")
                        .foregroundColor(.white)
                    
                    Text("İnternet bağlantısı yok - Sınırlı özellikler kullanılabilir")
                        .font(.caption)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation {
                            showBanner = false
                        }
                    }) {
                        Image(systemName: "xmark")
                            .foregroundColor(.white)
                            .font(.caption)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.orange)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            
            Spacer()
        }
        .animation(.easeInOut, value: showBanner)
        .onChange(of: networkManager.isOnline) { oldValue, newValue in
            if oldValue == true && newValue == false {
                showBanner = true
            } else if oldValue == false && newValue == true {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    withAnimation {
                        showBanner = false
                    }
                }
            }
        }

        .onAppear {
            showBanner = !networkManager.isOnline
        }
    }
}
