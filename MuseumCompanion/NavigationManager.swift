//
//  NavigationManager.swift
//  MuseumCompanion
//
//  Created by Bruno Acosta on 4/2/26.
//

import Foundation
import SwiftUI

// MARK: - Gallery Zone Model
struct GalleryZone: Identifiable, Equatable {
    let id: String
    let nameEN: String
    let nameES: String
    let mapPosition: CGPoint
    let mapRect: CGRect
    let color: Color
    
    static func == (lhs: GalleryZone, rhs: GalleryZone) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - NavigationManager
@Observable
class NavigationManager {
    
    var activeZoneId: String? = nil
    var visitedZoneIds: Set<String> = []
    
    let zones: [GalleryZone] = [
        GalleryZone(id: "cuban-exile",
                    nameEN: "Cuban Exile", nameES: "Exilio Cubano",
                    mapPosition: CGPoint(x: 25, y: 30),
                    mapRect: CGRect(x: 10, y: 20, width: 30, height: 20),
                    color: .blue),
        GalleryZone(id: "pedro-pan",
                    nameEN: "Operation Pedro Pan", nameES: "Operación Pedro Pan",
                    mapPosition: CGPoint(x: 75, y: 30),
                    mapRect: CGRect(x: 60, y: 20, width: 30, height: 20),
                    color: .purple),
        GalleryZone(id: "freedom-flights",
                    nameEN: "Freedom Flights", nameES: "Vuelos de la Libertad",
                    mapPosition: CGPoint(x: 25, y: 60),
                    mapRect: CGRect(x: 10, y: 50, width: 30, height: 20),
                    color: .orange),
        GalleryZone(id: "artifacts",
                    nameEN: "Personal Artifacts", nameES: "Artefactos Personales",
                    mapPosition: CGPoint(x: 75, y: 60),
                    mapRect: CGRect(x: 60, y: 50, width: 30, height: 20),
                    color: .red),
        GalleryZone(id: "entrance",
                    nameEN: "Main Entrance", nameES: "Entrada Principal",
                    mapPosition: CGPoint(x: 50, y: 90),
                    mapRect: CGRect(x: 35, y: 85, width: 30, height: 10),
                    color: .gray),
    ]
    
    func checkIn(to zoneId: String) {
        activeZoneId = zoneId
        visitedZoneIds.insert(zoneId)
    }
    
    func checkOut() {
        activeZoneId = nil
    }
    
    var activeZone: GalleryZone? {
        zones.first { $0.id == activeZoneId }
    }
    
    func hasVisited(_ zoneId: String) -> Bool {
        visitedZoneIds.contains(zoneId)
    }
    
    var progress: Double {
        let count = zones.filter { $0.id != "entrance" && visitedZoneIds.contains($0.id) }.count
        return Double(count) / 4.0
    }
}
