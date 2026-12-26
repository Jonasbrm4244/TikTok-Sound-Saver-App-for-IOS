import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager
    @EnvironmentObject private var extractor: TikTokExtractor

    @State private var selectedTab = 0
    @State private var showImportSheet = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView(showImportSheet: $showImportSheet)
                    .tabItem {
                        Label("Start", systemImage: "house.fill")
                    }
                    .tag(0)

                SearchView(showImportSheet: $showImportSheet)
                    .tabItem {
                        Label("Suche", systemImage: "magnifyingglass")
                    }
                    .tag(1)

                LibraryView(showImportSheet: $showImportSheet)
                    .tabItem {
                        Label("Bibliothek", systemImage: "books.vertical.fill")
                    }
                    .tag(2)
            }
            .tint(.white)

            if player.currentTrack != nil {
                MiniPlayerView()
                    .padding(.bottom, 54)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showImportSheet) {
            ImportSoundSheet()
                .environmentObject(store)
                .environmentObject(player)
                .environmentObject(extractor)
        }
        .fullScreenCover(isPresented: $player.isFullPlayerPresented) {
            FullPlayerView()
                .environmentObject(store)
                .environmentObject(player)
        }
    }
}
