import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager
    @Binding var showImportSheet: Bool

    @State private var showNewPlaylistAlert = false
    @State private var newPlaylistName = ""

    var body: some View {
        NavigationStack {
            ZStack {
                SoundifyTheme.background.ignoresSafeArea()

                List {
                    Section {
                        NavigationLink {
                            LikedSoundsView()
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    LinearGradient(
                                        colors: [Color.purple, Color.blue],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    Image(systemName: "heart.fill")
                                        .foregroundColor(.white)
                                        .font(.title3)
                                }
                                .frame(width: 54, height: 54)
                                .cornerRadius(8)

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Lieblingssounds")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    Text("\(store.likedTracks.count) Sounds")
                                        .font(.caption)
                                        .foregroundColor(SoundifyTheme.secondaryText)
                                }
                            }
                        }
                        .listRowBackground(SoundifyTheme.background)
                    }

                    Section {
                        ForEach(store.playlists) { playlist in
                            NavigationLink {
                                PlaylistDetailView(playlistID: playlist.id)
                            } label: {
                                HStack(spacing: 14) {
                                    ArtworkView(
                                        artworkURL: nil,
                                        gradientIndex: playlist.gradientIndex,
                                        cornerRadius: 8,
                                        iconName: "music.note.list"
                                    )
                                    .frame(width: 54, height: 54)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(playlist.name)
                                            .font(.headline)
                                            .foregroundColor(.white)
                                        Text("Playlist • \(playlist.trackIDs.count) Sounds")
                                            .font(.caption)
                                            .foregroundColor(SoundifyTheme.secondaryText)
                                    }
                                }
                            }
                            .listRowBackground(SoundifyTheme.background)
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                store.deletePlaylist(store.playlists[index])
                            }
                        }
                    } header: {
                        HStack {
                            Text("Playlists")
                                .foregroundColor(.white)
                            Spacer()
                            Button {
                                newPlaylistName = ""
                                showNewPlaylistAlert = true
                            } label: {
                                Label("Neu", systemImage: "plus")
                                    .font(.caption.bold())
                                    .foregroundColor(SoundifyTheme.accent)
                            }
                        }
                    }

                    Section("Alle Sounds (\(store.tracks.count))") {
                        if store.tracks.isEmpty {
                            Text("Noch keine Sounds vorhanden.")
                                .foregroundColor(SoundifyTheme.secondaryText)
                                .listRowBackground(SoundifyTheme.background)
                        } else {
                            ForEach(store.tracks) { track in
                                TrackRowView(track: track, contextTracks: store.tracks)
                                    .listRowBackground(SoundifyTheme.background)
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .padding(.bottom, player.currentTrack != nil ? 72 : 0)
            }
            .navigationTitle("Bibliothek")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        newPlaylistName = ""
                        showNewPlaylistAlert = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                    }

                    Button {
                        showImportSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(SoundifyTheme.accent)
                    }
                }
            }
            .alert("Neue Playlist", isPresented: $showNewPlaylistAlert) {
                TextField("Name der Playlist", text: $newPlaylistName)
                Button("Abbrechen", role: .cancel) {}
                Button("Erstellen") {
                    _ = store.createPlaylist(name: newPlaylistName)
                }
            }
        }
    }
}

struct LikedSoundsView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager

    var body: some View {
        ZStack {
            SoundifyTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    let liked = store.likedTracks
                    HStack(spacing: 12) {
                        Button {
                            if let first = liked.first {
                                player.play(track: first, in: liked)
                            }
                        } label: {
                            Label("Abspielen", systemImage: "play.fill")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(SoundifyTheme.accent)
                                .foregroundColor(.black)
                                .cornerRadius(25)
                        }
                        .disabled(liked.isEmpty)

                        Button {
                            player.playShuffled(tracks: liked)
                        } label: {
                            Label("Shuffle", systemImage: "shuffle")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(SoundifyTheme.card)
                                .foregroundColor(.white)
                                .cornerRadius(25)
                        }
                        .disabled(liked.isEmpty)
                    }

                    if liked.isEmpty {
                        Text("Tippe auf das Herz bei einem Sound, um ihn hier zu speichern.")
                            .foregroundColor(SoundifyTheme.secondaryText)
                            .padding(.top, 24)
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(liked) { track in
                                TrackRowView(track: track, contextTracks: liked)
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, player.currentTrack != nil ? 90 : 24)
            }
        }
        .navigationTitle("Lieblingssounds")
    }
}
