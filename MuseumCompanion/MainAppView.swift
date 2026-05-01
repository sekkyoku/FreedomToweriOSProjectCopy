//
//  MainAppView.swift
//  MuseumCompanion
//
//  Created by Bruno Acosta on 4/2/26.
//
//  Updated: added the "Voices" tab, which surfaces the new
//  Pedro Pan storytellers feature suite.
//

import SwiftUI

struct MainAppView: View {
    @State var navManager = NavigationManager()
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DiscoverView()
                .tabItem {
                    Image(systemName: "safari")
                    Text("Discover")
                }
                .tag(0)

            VoicesGalleryView()
                .tabItem {
                    Image(systemName: "quote.bubble")
                    Text("Voices")
                }
                .tag(1)

            MuseumMapView()
                .tabItem {
                    Image(systemName: "map")
                    Text("Map")
                }
                .tag(2)

            GameView()
                .tabItem {
                    Image(systemName: "gamecontroller")
                    Text("Play")
                }
                .tag(3)

            InfoView()
                .tabItem {
                    Image(systemName: "info.circle")
                    Text("Info")
                }
                .tag(4)
        }
        .tint(.black)
        .environment(navManager)
    }
}
