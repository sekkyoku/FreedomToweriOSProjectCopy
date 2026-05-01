//
//  ExhibitStore.swift
//  MuseumCompanion
//
//  Created by Bruno Acosta on 4/2/26.
//

import Foundation

struct Exhibit: Identifiable {
    let id: String
    let nameEN: String
    let nameES: String
    let descriptionEN: String
    let descriptionES: String
    let room: String
    let floor: Int
    let duration: String
}

class ExhibitStore {
    static let shared = ExhibitStore()
    
    let exhibits: [Exhibit] = [
        Exhibit(id: "cuban-exile",
                nameEN: "Cuban Exile", nameES: "Exilio Cubano",
                descriptionEN: "Stories of those who fled Castro's regime and found refuge in Miami",
                descriptionES: "Historias de aquellos que huyen del régimen de Castro y encontraron refugio en Miami",
                room: "Gallery A", floor: 1, duration: "25 mins"),
        Exhibit(id: "pedro-pan",
                nameEN: "Operation Pedro Pan", nameES: "Operación Pedro Pan",
                descriptionEN: "Over 14,000 unaccompanied Cuban children sent to the United States",
                descriptionES: "Más de 14,000 niños cubanos no acompañados enviados a los Estados Unidos",
                room: "Gallery B", floor: 1, duration: "20 mins"),
        Exhibit(id: "freedom-flights",
                nameEN: "Freedom Flights", nameES: "Vuelos de la Libertad",
                descriptionEN: "The twice-daily airlift that brought over 250,000 Cubans to freedom",
                descriptionES: "El puente aéreo que trajo más de 250,000 cubanos a la libertad",
                room: "Gallery C", floor: 1, duration: "30 mins"),
        Exhibit(id: "artifacts",
                nameEN: "Personal Artifacts", nameES: "Artefactos Personales",
                descriptionEN: "Belongings and mementos carried by Cuban refugees",
                descriptionES: "Pertenencias y recuerdos llevados por refugiados cubanos",
                room: "Gallery D", floor: 1, duration: "18 mins"),
        Exhibit(id: "entrance",
                nameEN: "Main Entrance", nameES: "Entrada Principal",
                descriptionEN: "Welcome to the Freedom Tower",
                descriptionES: "Bienvenido a la Torre de la Libertad",
                room: "Lobby", floor: 1, duration: ""),
    ]
    
    func exhibit(for id: String) -> Exhibit? {
        exhibits.first { $0.id == id }
    }
    
    func name(for id: String, language: String = "en") -> String {
        guard let exhibit = exhibit(for: id) else { return "Unknown" }
        return language == "es" ? exhibit.nameES : exhibit.nameEN
    }
}
