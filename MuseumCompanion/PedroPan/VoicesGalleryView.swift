//
//  VoicesGalleryView.swift
//  MuseumCompanion
//
//  The main entry point into the "Voices of Pedro Pan" feature.
//
//  Three sections, in order:
//    1. Voice of the Day card — large, hero treatment.
//    2. Favorites strip — horizontal scroll, only shown when non-empty.
//    3. All voices — toggleable between "by year" timeline and a flat grid.
//
//  All data comes from the shared `PedroPanStore`. We deliberately do *no*
//  decoding here; this view is purely presentational over the store's published
//  state, which keeps the file readable and easy to reason about.
//

import SwiftUI

struct VoicesGalleryView: View {

    @State private var store = PedroPanStore.shared
    @State private var language: String = "en"
    @State private var layout: Layout = .timeline
    @State private var searchText: String = ""
    @State private var selectedStorytellerId: String?

    private enum Layout: String, CaseIterable {
        case timeline, grid

        func label(_ language: String) -> String {
            switch self {
            case .timeline: return language == "es" ? "Cronología" : "Timeline"
            case .grid:     return language == "es" ? "Cuadrícula" : "Grid"
            }
        }
    }

    var body: some View {
        ZStack {
            if let id = selectedStorytellerId, let s = store.storyteller(id: id) {
                StoryDetailView(storyteller: s, language: language) {
                    selectedStorytellerId = nil
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                listContent
            }
        }
        .animation(.easeInOut(duration: 0.25), value: selectedStorytellerId)
    }

    // MARK: - List content

    private var listContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header

                if let error = store.loadError {
                    errorBanner(error)
                }

                voiceOfTheDaySection
                favoritesSection
                searchField
                allVoicesSection
            }
            .padding(.bottom, 100)
        }
        .background(Color(.systemGroupedBackground))
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(language == "en" ? "Voices of Pedro Pan" : "Voces de Pedro Pan")
                    .font(.title2.weight(.semibold))
                Text(language == "en"
                     ? "Personal stories from the children of Operation Pedro Pan"
                     : "Historias personales de los niños de la Operación Pedro Pan")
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
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            VStack(alignment: .leading, spacing: 4) {
                Text(language == "en" ? "Couldn't load voices" : "No se pudieron cargar las voces")
                    .font(.subheadline.weight(.semibold))
                Text(message)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button(language == "en" ? "Retry" : "Reintentar") {
                store.reload()
            }
            .font(.caption.weight(.semibold))
        }
        .padding(16)
        .background(.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 24)
    }

    // MARK: - Voice of the Day

    @ViewBuilder
    private var voiceOfTheDaySection: some View {
        if let voice = store.voiceOfTheDay() {
            VStack(alignment: .leading, spacing: 12) {
                Text(language == "en" ? "Voice of the Day" : "Voz del Día")
                    .font(.headline)
                    .padding(.horizontal, 24)

                VoiceOfTheDayCard(
                    storyteller: voice,
                    language: language,
                    isFavorite: store.favorites.isFavorite(voice.id),
                    onTap: { selectedStorytellerId = voice.id },
                    onToggleFavorite: { store.favorites.toggle(voice.id) }
                )
                .padding(.horizontal, 24)
            }
        }
    }

    // MARK: - Favorites strip

    @ViewBuilder
    private var favoritesSection: some View {
        let favs = store.favoriteStorytellers()
        if !favs.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(language == "en" ? "Your favorites" : "Tus favoritos")
                        .font(.headline)
                    Spacer()
                    Text("\(favs.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 24)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(favs) { s in
                            StorytellerThumb(storyteller: s) {
                                selectedStorytellerId = s.id
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
    }

    // MARK: - Search

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundColor(.secondary)
            TextField(language == "en" ? "Search by name" : "Buscar por nombre",
                      text: $searchText)
                .autocorrectionDisabled()
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                }
            }
        }
        .padding(12)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal, 24)
    }

    // MARK: - All voices

    @ViewBuilder
    private var allVoicesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(language == "en" ? "All voices" : "Todas las voces")
                    .font(.headline)
                Spacer()
                Picker("", selection: $layout) {
                    ForEach(Layout.allCases, id: \.self) { l in
                        Text(l.label(language)).tag(l)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 180)
            }
            .padding(.horizontal, 24)

            if !searchText.isEmpty {
                searchResults
            } else {
                switch layout {
                case .timeline: timelineLayout
                case .grid:     gridLayout
                }
            }
        }
    }

    private var searchResults: some View {
        let results = store.search(searchText)
        return VStack(spacing: 8) {
            ForEach(results) { s in
                StorytellerRow(
                    storyteller: s,
                    language: language,
                    isFavorite: store.favorites.isFavorite(s.id),
                    onTap: { selectedStorytellerId = s.id },
                    onToggleFavorite: { store.favorites.toggle(s.id) }
                )
                .padding(.horizontal, 24)
            }
            if results.isEmpty {
                Text(language == "en" ? "No matches." : "Sin coincidencias.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 24)
            }
        }
    }

    private var timelineLayout: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(store.groupedByYear(), id: \.year) { group in
                VStack(alignment: .leading, spacing: 8) {
                    Text(String(group.year))
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(.black)
                        .clipShape(Capsule())
                        .padding(.horizontal, 24)

                    VStack(spacing: 8) {
                        ForEach(group.storytellers) { s in
                            StorytellerRow(
                                storyteller: s,
                                language: language,
                                isFavorite: store.favorites.isFavorite(s.id),
                                onTap: { selectedStorytellerId = s.id },
                                onToggleFavorite: { store.favorites.toggle(s.id) }
                            )
                            .padding(.horizontal, 24)
                        }
                    }
                }
            }
        }
        .onAppear {
            // Prefetch portraits for the visible band — rate-limited inside the store.
            store.prefetchPortraits(for: store.storytellers.prefix(20).map(\.id))
        }
    }

    private var gridLayout: some View {
        let columns = [GridItem(.adaptive(minimum: 110), spacing: 12)]
        return LazyVGrid(columns: columns, spacing: 12) {
            ForEach(store.storytellers) { s in
                StorytellerThumb(storyteller: s) {
                    selectedStorytellerId = s.id
                }
            }
        }
        .padding(.horizontal, 24)
        .onAppear {
            store.prefetchPortraits(for: store.storytellers.map(\.id))
        }
    }
}

// MARK: - Voice of the Day card

private struct VoiceOfTheDayCard: View {
    let storyteller: PedroPanStoryteller
    let language: String
    let isFavorite: Bool
    let onTap: () -> Void
    let onToggleFavorite: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomLeading) {
                portrait
                    .frame(height: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                LinearGradient(
                    colors: [.black.opacity(0.0), .black.opacity(0.85)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 280)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(language == "en" ? "TODAY" : "HOY")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.white)
                            .foregroundColor(.black)
                            .clipShape(Capsule())
                        Spacer()
                        Button(action: onToggleFavorite) {
                            Image(systemName: isFavorite ? "heart.fill" : "heart")
                                .font(.title3)
                                .foregroundColor(isFavorite ? .red : .white)
                                .padding(8)
                                .background(.black.opacity(0.4))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Text(storyteller.fullName)
                        .font(.title3.weight(.bold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                    Text((language == "en" ? "Arrived " : "Llegó ") + storyteller.arrival(language: language))
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.85))

                    Text(storyteller.featuredQuote(language: language))
                        .font(.footnote.italic())
                        .foregroundColor(.white.opacity(0.95))
                        .lineLimit(3)
                        .padding(.top, 6)
                }
                .padding(16)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var portrait: some View {
        if let asset = storyteller.portraitAssetName {
            Image(asset)
                .resizable()
                .scaledToFill()
        } else {
            Rectangle().fill(.gray.opacity(0.3))
        }
    }
}

// MARK: - Row

private struct StorytellerRow: View {
    let storyteller: PedroPanStoryteller
    let language: String
    let isFavorite: Bool
    let onTap: () -> Void
    let onToggleFavorite: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                portraitThumb
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 4) {
                    Text(storyteller.fullName)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.primary)
                        .lineLimit(2)
                    Text(storyteller.arrival(language: language))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(storyteller.featuredQuote(language: language))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                Button(action: onToggleFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .foregroundColor(isFavorite ? .red : .gray)
                        .padding(8)
                }
                .buttonStyle(.plain)
            }
            .padding(12)
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var portraitThumb: some View {
        if let asset = storyteller.portraitAssetName {
            Image(asset).resizable().scaledToFill()
        } else {
            ZStack {
                Color.gray.opacity(0.2)
                Image(systemName: "person.fill").foregroundColor(.gray)
            }
        }
    }
}

// MARK: - Square thumb

private struct StorytellerThumb: View {
    let storyteller: PedroPanStoryteller
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 6) {
                ZStack(alignment: .bottomLeading) {
                    portrait
                        .frame(width: 110, height: 110)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    LinearGradient(
                        colors: [.black.opacity(0.0), .black.opacity(0.6)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(width: 110, height: 110)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    Text(storyteller.fullName)
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .padding(8)
                }
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var portrait: some View {
        if let asset = storyteller.portraitAssetName {
            Image(asset).resizable().scaledToFill()
        } else {
            ZStack {
                Color.gray.opacity(0.2)
                Image(systemName: "person.fill").foregroundColor(.gray)
            }
        }
    }
}
