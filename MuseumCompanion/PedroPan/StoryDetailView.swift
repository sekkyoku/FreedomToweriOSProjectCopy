//
//  StoryDetailView.swift
//  MuseumCompanion
//
//  Detail view for a single Pedro Pan storyteller.
//
//  Layout:
//    • Hero portrait with back button + favorite toggle.
//    • Name, arrival date, year badge.
//    • Quote 1 — large pull quote in the chosen language.
//    • Photo strip — horizontal scroll of all photos for this person.
//    • Quote 2 — second quote, when present.
//    • Footer: tap to "play audio" placeholder + "view in AR" placeholder, matching
//      the existing ExhibitDetailView affordances so the design feels of-a-piece.
//

import SwiftUI

struct StoryDetailView: View {

    let storyteller: PedroPanStoryteller
    let language: String
    let onBack: () -> Void

    @State private var store = PedroPanStore.shared
    @State private var lightboxAsset: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                meta
                if let q1 = storyteller.quotes(language: language).first {
                    quoteBlock(q1, accent: true)
                        .padding(.horizontal, 24)
                        .padding(.top, 20)
                }
                if storyteller.photos.count > 1 {
                    photoStrip
                        .padding(.top, 24)
                }
                if storyteller.quotes(language: language).count > 1 {
                    quoteBlock(storyteller.quotes(language: language)[1], accent: false)
                        .padding(.horizontal, 24)
                        .padding(.top, 20)
                }
                actionButtons
                    .padding(.horizontal, 24)
                    .padding(.top, 28)
            }
            .padding(.bottom, 100)
        }
        .background(Color(.systemGroupedBackground))
        .ignoresSafeArea(edges: .top)
        .overlay {
            if let asset = lightboxAsset {
                Lightbox(assetName: asset) { lightboxAsset = nil }
            }
        }
    }

    // MARK: - Hero

    private var hero: some View {
        ZStack(alignment: .top) {
            heroImage
                .frame(height: 360)
                .clipped()

            LinearGradient(
                colors: [.black.opacity(0.55), .clear, .black.opacity(0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 360)

            HStack {
                Button(action: onBack) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text(language == "en" ? "Back" : "Atrás")
                    }
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.4))
                    .clipShape(Capsule())
                }
                Spacer()
                Button {
                    store.favorites.toggle(storyteller.id)
                } label: {
                    Image(systemName: store.favorites.isFavorite(storyteller.id) ? "heart.fill" : "heart")
                        .foregroundColor(store.favorites.isFavorite(storyteller.id) ? .red : .white)
                        .padding(10)
                        .background(.black.opacity(0.4))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 56)
        }
    }

    @ViewBuilder
    private var heroImage: some View {
        if let asset = storyteller.portraitAssetName {
            Image(asset)
                .resizable()
                .scaledToFill()
                .onTapGesture { lightboxAsset = asset }
        } else {
            Rectangle().fill(.gray.opacity(0.3))
        }
    }

    // MARK: - Meta

    private var meta: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let year = storyteller.arrivalYear {
                Text(String(year))
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.black)
                    .clipShape(Capsule())
            }
            Text(storyteller.fullName)
                .font(.title.weight(.bold))
            HStack(spacing: 6) {
                Image(systemName: "airplane.arrival")
                    .foregroundColor(.secondary)
                Text(language == "en"
                     ? "Arrived \(storyteller.arrival(language: language))"
                     : "Llegó \(storyteller.arrival(language: language))")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
    }

    // MARK: - Quote block

    private func quoteBlock(_ quote: String, accent: Bool) -> some View {
        let trimmed = quote.trimmingCharacters(
            in: CharacterSet(charactersIn: "“”\"' \n\t")
        )
        return HStack(alignment: .top, spacing: 12) {
            Rectangle()
                .fill(accent ? .black : Color.gray.opacity(0.4))
                .frame(width: 3)
            Text("“\(trimmed)”")
                .font(accent ? .body.italic() : .subheadline.italic())
                .foregroundColor(accent ? .primary : .secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Photo strip

    private var photoStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(language == "en" ? "Photos" : "Fotos")
                .font(.headline)
                .padding(.horizontal, 24)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(storyteller.photos.enumerated()), id: \.offset) { _, asset in
                        Button {
                            lightboxAsset = asset
                        } label: {
                            Image(asset)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 140, height: 180)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)
            }
        }
    }

    // MARK: - Actions

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {} label: {
                HStack {
                    Image(systemName: "headphones")
                    Text(language == "en" ? "Listen to this story" : "Escuchar esta historia")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(.black)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            Button {} label: {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                    Text(language == "en" ? "Share quote" : "Compartir cita")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(.gray.opacity(0.1))
                .foregroundColor(.primary)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

// MARK: - Lightbox

private struct Lightbox: View {
    let assetName: String
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.95).ignoresSafeArea()
            VStack {
                HStack {
                    Spacer()
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.title3)
                            .foregroundColor(.white)
                            .padding(12)
                            .background(.white.opacity(0.15))
                            .clipShape(Circle())
                    }
                }
                .padding()
                Spacer()
                Image(assetName)
                    .resizable()
                    .scaledToFit()
                    .padding(.horizontal, 12)
                Spacer()
            }
        }
        .onTapGesture(perform: onDismiss)
        .transition(.opacity)
    }
}
