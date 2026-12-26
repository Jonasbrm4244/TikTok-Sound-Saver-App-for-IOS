import SwiftUI

@main
struct TikTokSoundSaverApp: App {
    @StateObject private var store = LibraryStore()
    @StateObject private var player = AudioPlayerManager()
    @StateObject private var extractor = TikTokExtractor()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(player)
                .environmentObject(extractor)
                .onAppear {
                    player.attachStore(store)
                }
        }
    }
}
