//
//  MuseumMapView.swift
//  MuseumCompanion
//
//  Created by Bruno Acosta on 4/2/26.
//

import SwiftUI

struct MuseumMapView: View {
    @Environment(NavigationManager.self) var navManager
    @State private var selectedZone: GalleryZone? = nil
    
    var body: some View {
        VStack(spacing: 0) {
            headerView
            
            // Instruction hint
            if navManager.activeZoneId == nil {
                HStack(spacing: 8) {
                    Image(systemName: "hand.tap")
                        .foregroundColor(.black)
                    Text("Tap the gallery you're standing in")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 20)
                .background(.black.opacity(0.05))
                .clipShape(Capsule())
                .padding(.bottom, 8)
            }
            
            // Progress
            if !navManager.visitedZoneIds.isEmpty {
                progressBar
                    .padding(.horizontal, 24)
                    .padding(.bottom, 8)
            }
            
            // Interactive Map
            GeometryReader { geo in
                let s = geo.size.width / 100.0
                
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.systemGray6))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color(.systemGray4), lineWidth: 1)
                        )
                    
                    // Corridor
                    Rectangle()
                        .fill(Color(.systemGray5))
                        .frame(width: 10 * s, height: 80 * s)
                        .position(x: 50 * s, y: 50 * s)
                    
                    // Gallery rooms (tappable)
                    ForEach(navManager.zones) { zone in
                        let isActive = navManager.activeZoneId == zone.id
                        let isVisited = navManager.hasVisited(zone.id)
                        
                        ZStack {
                            Rectangle()
                                .fill(isActive ? zone.color.opacity(0.12) :
                                        zone.id == "entrance" ? Color(.systemGray6) : .white)
                                .overlay(
                                    Rectangle().strokeBorder(
                                        isActive ? zone.color : Color(.systemGray4),
                                        lineWidth: isActive ? 2 : 0.5
                                    )
                                )
                            
                            // Gallery label
                            VStack(spacing: 2) {
                                if isVisited && !isActive {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: max(10, s * 3)))
                                        .foregroundColor(.green)
                                }
                                Text(zone.nameEN)
                                    .font(.system(size: max(8, s * 2.8)))
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .frame(width: zone.mapRect.width * s,
                               height: zone.mapRect.height * s)
                        .position(x: zone.mapRect.midX * s,
                                  y: zone.mapRect.midY * s)
                        .onTapGesture {
                            withAnimation(.spring(duration: 0.3)) {
                                navManager.checkIn(to: zone.id)
                            }
                        }
                    }
                    
                    // User position dot
                    if let zone = navManager.activeZone {
                        Circle()
                            .fill(.black)
                            .frame(width: 18, height: 18)
                            .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
                            .overlay(
                                Circle().fill(.white).frame(width: 8, height: 8)
                            )
                            .position(x: zone.mapPosition.x * s,
                                      y: zone.mapPosition.y * s)
                            .transition(.scale.combined(with: .opacity))
                            .allowsHitTesting(false)
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .padding(.horizontal, 24)
            
            // Active zone card
            if let zone = navManager.activeZone {
                activeZoneCard(for: zone)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.spring(duration: 0.4), value: zone.id)
            }
            
            Spacer()
        }
        .sheet(item: $selectedZone) { zone in
            ExhibitSheetView(
                zone: zone,
                exhibit: ExhibitStore.shared.exhibit(for: zone.id)
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }
    
    // MARK: - Progress Bar
    
    var progressBar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(navManager.visitedZoneIds.subtracting(["entrance"]).count) of 4 exhibits visited")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(Int(navManager.progress * 100))%")
                    .font(.caption.weight(.semibold))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(.systemGray5))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(.black)
                        .frame(width: geo.size.width * navManager.progress)
                        .animation(.spring(duration: 0.5), value: navManager.progress)
                }
            }
            .frame(height: 6)
        }
    }
    
    // MARK: - Active Zone Card
    
    func activeZoneCard(for zone: GalleryZone) -> some View {
        Button {
            selectedZone = zone
        } label: {
            HStack(spacing: 16) {
                Circle().fill(zone.color).frame(width: 12, height: 12)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("You're in")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                    Text(zone.nameEN)
                        .font(.headline)
                        .foregroundColor(.white)
                }
                
                Spacer()
                
                Text("Explore")
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.white)
                    .foregroundColor(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .padding(20)
            .background(.black)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }
    
    // MARK: - Header
    
    var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Museum Map")
                .font(.title2.weight(.semibold))
            Text("Tap a gallery to check in")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

// MARK: - Exhibit Sheet

struct ExhibitSheetView: View {
    let zone: GalleryZone
    let exhibit: Exhibit?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Circle().fill(zone.color).frame(width: 10, height: 10)
                Text(zone.nameEN)
                    .font(.title3.weight(.semibold))
                Spacer()
            }
            
            if let exhibit = exhibit {
                Text(exhibit.descriptionEN)
                    .font(.body)
                    .foregroundColor(.secondary)
                
                if !exhibit.duration.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "clock").font(.caption)
                        Text(exhibit.duration).font(.subheadline)
                    }
                    .foregroundColor(.secondary)
                }
                
                Button {
                    // Future: play audio
                } label: {
                    HStack {
                        Image(systemName: "headphones")
                        Text("Listen to Audio Tour")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(.black)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                Button {
                    // Future: 3D viewer
                } label: {
                    HStack {
                        Image(systemName: "cube")
                        Text("View 3D Artifacts")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color(.systemGray6))
                    .foregroundColor(.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            
            Spacer()
        }
        .padding(24)
    }
}
