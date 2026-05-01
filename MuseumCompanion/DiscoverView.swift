//
//  DiscoverView.swift
//  MuseumCompanion
//
//  Created by Bruno Acosta on 4/2/26.
//

import SwiftUI

struct DiscoverView: View {
    @Environment(NavigationManager.self) var navManager
    @State private var selectedExhibit: Exhibit? = nil
    @State private var language: String = "en"
    
    var body: some View {
        if let exhibit = selectedExhibit {
            ExhibitDetailView(exhibit: exhibit, language: language) {
                selectedExhibit = nil
            }
        } else {
            exhibitListView
        }
    }
    
    var exhibitListView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Discover")
                            .font(.title2.weight(.semibold))
                        Text(language == "en" ? "Explore our exhibits" : "Explora nuestras exhibiciones")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                    Spacer()
                    Button {
                        language = language == "en" ? "es" : "en"
                    } label: {
                        Text(language == "en" ? "🇺🇸" : "🇪🇸")
                            .font(.title2)
                            .padding(8)
                            .background(.gray.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                
                // Featured
                VStack(alignment: .leading, spacing: 12) {
                    Text(language == "en" ? "Featured" : "Destacados")
                        .font(.headline)
                        .padding(.horizontal, 24)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            ForEach(ExhibitStore.shared.exhibits.prefix(3)) { exhibit in
                                FeaturedCard(exhibit: exhibit, language: language,
                                             isActive: navManager.activeZoneId == exhibit.id) {
                                    selectedExhibit = exhibit
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                }
                
                // All Exhibits
                VStack(alignment: .leading, spacing: 12) {
                    Text(language == "en" ? "All Exhibits" : "Todas las Exhibiciones")
                        .font(.headline)
                        .padding(.horizontal, 24)
                    
                    ForEach(ExhibitStore.shared.exhibits) { exhibit in
                        RowCard(exhibit: exhibit, language: language,
                                isActive: navManager.activeZoneId == exhibit.id,
                                isVisited: navManager.hasVisited(exhibit.id)) {
                            selectedExhibit = exhibit
                        }
                        .padding(.horizontal, 24)
                    }
                }
            }
            .padding(.bottom, 100)
        }
        .background(Color(.systemGroupedBackground))
    }
}

// MARK: - Featured Card

struct FeaturedCard: View {
    let exhibit: Exhibit
    let language: String
    let isActive: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [.black.opacity(0.8), .black.opacity(0.4)],
                                startPoint: .bottomLeading,
                                endPoint: .topTrailing
                            )
                        )
                        .frame(height: 180)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        if isActive {
                            Text("📍 You're here")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.white)
                                .clipShape(Capsule())
                        }
                        
                        Text(language == "en" ? exhibit.nameEN : exhibit.nameES)
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        if !exhibit.duration.isEmpty {
                            HStack(spacing: 4) {
                                Image(systemName: "clock").font(.caption2)
                                Text(exhibit.duration).font(.caption)
                            }
                            .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    .padding(16)
                }
                
                Text(exhibit.room)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(width: 260)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Row Card

struct RowCard: View {
    let exhibit: Exhibit
    let language: String
    let isActive: Bool
    let isVisited: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(.black.opacity(0.1))
                    .frame(width: 64, height: 64)
                    .overlay(
                        Image(systemName: "photo").foregroundColor(.gray)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(language == "en" ? exhibit.nameEN : exhibit.nameES)
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.primary)
                        if isActive {
                            Text("HERE")
                                .font(.system(size: 9, weight: .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.black)
                                .foregroundColor(.white)
                                .clipShape(Capsule())
                        } else if isVisited {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption2)
                                .foregroundColor(.green)
                        }
                    }
                    
                    Text(language == "en" ? exhibit.descriptionEN : exhibit.descriptionES)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                    
                    HStack(spacing: 12) {
                        Text(exhibit.room).font(.caption2).foregroundColor(.secondary)
                        if !exhibit.duration.isEmpty {
                            HStack(spacing: 2) {
                                Image(systemName: "clock").font(.caption2)
                                Text(exhibit.duration).font(.caption2)
                            }
                            .foregroundColor(.secondary)
                        }
                    }
                }
                
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundColor(.gray)
            }
            .padding(16)
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Exhibit Detail

struct ExhibitDetailView: View {
    let exhibit: Exhibit
    let language: String
    let onBack: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ZStack(alignment: .topLeading) {
                    Rectangle()
                        .fill(LinearGradient(colors: [.black, .black.opacity(0.6)],
                                             startPoint: .bottom, endPoint: .top))
                        .frame(height: 280)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Button(action: onBack) {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                Text(language == "en" ? "Back" : "Atrás")
                            }
                            .font(.subheadline)
                            .foregroundColor(.white)
                            .padding(10)
                            .background(.white.opacity(0.2))
                            .clipShape(Capsule())
                        }
                        
                        Spacer()
                        
                        Text(exhibit.room)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                        Text(language == "en" ? exhibit.nameEN : exhibit.nameES)
                            .font(.title.weight(.bold))
                            .foregroundColor(.white)
                        if !exhibit.duration.isEmpty {
                            HStack(spacing: 4) {
                                Image(systemName: "clock")
                                Text(exhibit.duration)
                            }
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    .padding(24)
                }
                
                VStack(alignment: .leading, spacing: 16) {
                    Text(language == "en" ? exhibit.descriptionEN : exhibit.descriptionES)
                        .font(.body)
                        .foregroundColor(.secondary)
                    
                    Button {} label: {
                        HStack {
                            Image(systemName: "headphones")
                            Text(language == "en" ? "Listen to Audio Tour" : "Escuchar Tour de Audio")
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(.black)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    
                    Button {} label: {
                        HStack {
                            Image(systemName: "cube")
                            Text(language == "en" ? "View 3D Artifacts" : "Ver Artefactos 3D")
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(.gray.opacity(0.1))
                        .foregroundColor(.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(.horizontal, 24)
            }
            .padding(.bottom, 100)
        }
        .background(Color(.systemGroupedBackground))
        .ignoresSafeArea(edges: .top)
    }
}
