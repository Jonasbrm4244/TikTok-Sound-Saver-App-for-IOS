import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager
    @Binding var showImportSheet: Bool

    @State private var query = ""

    private var filteredTracks: [SoundTrack] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if trimmed.isEmpty { return store.tracks }
        return store.tracks.filter {
            $0.title.lowercased().contains(trimmed) || $0.artist.lowercased().contains(trimmed)
        }
    }

    private var filteredPlaylists: [Playlist] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if trimmed.isEmpty { return [] }
        return store.playlists.filter {
            $0.name.lowercased().contains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                SoundifyTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("Suche")
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)

                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.black)
                            TextField("Sounds oder Creators suchen...", text: $query)
                                .foregroundColor(.black)
                                .autocorrectionDisabled()
                            if !query.isEmpty {
                                Button {
                                    query = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .padding(12)
                        .background(Color.white)
                        .cornerRadius(10)

                        Button {
                            showImportSheet = true
                        } label: {
                            HStack {
                                Image(systemName: "link.badge.plus")
                                    .font(.title3)
                                    .foregroundColor(SoundifyTheme.accent)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Neuen TikTok-Sound hinzufügen")
                                        .font(.subheadline.bold())
                                        .foregroundColor(.white)
                                    Text("Link einfügen oder aus Fotos/Dateien laden")
                                        .font(.caption)
                                        .foregroundColor(SoundifyTheme.secondaryText)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(SoundifyTheme.secondaryText)
                            }
                            .padding()
                            .background(SoundifyTheme.surface)
                            .cornerRadius(12)
                        }

                        if !filteredPlaylists.isEmpty {
                            Text("Playlists")
                                .font(.headline)
                                .foregroundColor(.white)
                            ForEach(filteredPlaylists) { playlist in
                                NavigationLink {
                                    PlaylistDetailView(playlistID: playlist.id)
                                } label: {
                                    HStack(spacing: 12) {
                                        ArtworkView(
                                            artworkURL: nil,
                                            gradientIndex: playlist.gradientIndex,
                                            cornerRadius: 6,
                                            iconName: "music.note.list"
                                        )
                                        .frame(width: 48, height: 48)
                                        VStack(alignment: .leading) {
                                            Text(playlist.name)
                                                .foregroundColor(.white)
                                                .font(.body.weight(.semibold))
                                            Text("\(playlist.trackIDs.count) Sounds")
                                                .foregroundColor(SoundifyTheme.secondaryText)
                                                .font(.caption)
                                        }
                                        Spacer()
                                    }
                                }
                            }
                        }

                        Text(query.isEmpty ? "Alle Sounds" : "Ergebnisse")
                            .font(.headline)
                            .foregroundColor(.white)

                        if filteredTracks.isEmpty {
                            Text("Keine passenden Sounds gefunden.")
                                .foregroundColor(SoundifyTheme.secondaryText)
                                .padding(.top, 20)
                        } else {
                            LazyVStack(spacing: 10) {
                                ForEach(filteredTracks) { track in
                                    TrackRowView(track: track, contextTracks: filteredTracks)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 12)
                    .padding(.bottom, player.currentTrack != nil ? 90 : 24)
                }
            }
            .navigationBarHidden(true)
        }
    }
}
