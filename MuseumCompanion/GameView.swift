//
//  GameView.swift
//  MuseumCompanion
//
//  Created by Bruno Acosta on 4/2/26.
//

import SwiftUI

struct GameView: View {
    @Environment(NavigationManager.self) var navManager
    
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 48))
                .foregroundColor(.gray.opacity(0.4))
            
            Text("Museum Challenge")
                .font(.title2.weight(.semibold))
            
            Text("Visit all 4 exhibits to unlock trivia questions and earn points!")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            // Show progress from visited zones
            Text("\(Int(navManager.progress * 100))% explored")
                .font(.headline)
                .foregroundColor(navManager.progress >= 1.0 ? .green : .secondary)
            
            Button {
                // Future: start game
            } label: {
                Text(navManager.progress >= 1.0 ? "Start Challenge" : "Keep Exploring")
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(navManager.progress >= 1.0 ? .black : .gray.opacity(0.15))
                    .foregroundColor(navManager.progress >= 1.0 ? .white : .secondary)
                    .clipShape(Capsule())
            }
            .disabled(navManager.progress < 1.0)
            
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}
