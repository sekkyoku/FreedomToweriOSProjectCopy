//
//  InfoView.swift
//  MuseumCompanion
//
//  Created by Bruno Acosta on 4/2/26.
//

import SwiftUI

struct InfoView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Information")
                        .font(.title2.weight(.semibold))
                    Text("Plan your visit")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                
                VStack(spacing: 12) {
                    InfoCard(icon: "clock", title: "Hours",
                             detail: "Mon–Sat: 10 AM – 5 PM\nSunday: 12 PM – 5 PM")
                    InfoCard(icon: "mappin.and.ellipse", title: "Location",
                             detail: "600 Biscayne Blvd\nMiami, FL 33132")
                    InfoCard(icon: "ticket", title: "Admission",
                             detail: "Free admission for all visitors")
                    InfoCard(icon: "wifi", title: "Accessibility",
                             detail: "Wheelchair accessible\nFree Wi-Fi available")
                }
                .padding(.horizontal, 24)
            }
            .padding(.bottom, 100)
        }
        .background(Color(.systemGroupedBackground))
    }
}

struct InfoCard: View {
    let icon: String
    let title: String
    let detail: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.black)
                .frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.subheadline).foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
