import SwiftUI

struct PlaylistDetailView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager

    let playlistID: UUID
    @State private var showAddTracks = false
    @State private var showRenameAlert = false
    @State private var renameText = ""

    private var playlist: Playlist? {
        store.playlists.first(where: { $0.id == playlistID })
    }

    var body: some View {
        ZStack {
            SoundifyTheme.background.ignoresSafeArea()

            if let playlist {
                let playlistTracks = store.tracks(for: playlist)

                ScrollView {
                    VStack(spacing: 18) {
                        ArtworkView(
                            artworkURL: nil,
                            gradientIndex: playlist.gradientIndex,
                            cornerRadius: 12,
                            iconName: "music.note.list"
                        )
                        .frame(width: 180, height: 180)
                        .shadow(color: .black.opacity(0.4), radius: 16, y: 8)
                        .padding(.top, 12)

                        VStack(spacing: 4) {
                            Text(playlist.name)
                                .font(.title2.bold())
                                .foregroundColor(.white)
                            Text("\(playlistTracks.count) Sounds")
                                .font(.subheadline)
                                .foregroundColor(SoundifyTheme.secondaryText)
                        }

                        HStack(spacing: 12) {
                            Button {
                                if let first = playlistTracks.first {
                                    player.play(track: first, in: playlistTracks)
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
                            .disabled(playlistTracks.isEmpty)

                            Button {
                                player.playShuffled(tracks: playlistTracks)
                            } label: {
                                Label("Shuffle", systemImage: "shuffle")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(SoundifyTheme.card)
                                    .foregroundColor(.white)
                                    .cornerRadius(25)
                            }
                            .disabled(playlistTracks.isEmpty)
                        }

                        if playlistTracks.isEmpty {
                            VStack(spacing: 12) {
                                Text("Diese Playlist ist noch leer.")
                                    .foregroundColor(SoundifyTheme.secondaryText)
                                Button("Sounds hinzufügen") {
                                    showAddTracks = true
                                }
                                .font(.subheadline.bold())
                                .foregroundColor(SoundifyTheme.accent)
                            }
                            .padding(.top, 24)
                        } else {
                            LazyVStack(spacing: 10) {
                                ForEach(playlistTracks) { track in
                                    TrackRowView(
                                        track: track,
                                        contextTracks: playlistTracks,
                                        onRemoveFromPlaylist: {
                                            store.removeTrack(track.id, from: playlist.id)
                                        }
                                    )
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, player.currentTrack != nil ? 90 : 24)
                }
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            showAddTracks = true
                        } label: {
                            Image(systemName: "plus")
                        }

                        Menu {
                            Button {
                                renameText = playlist.name
                                showRenameAlert = true
                            } label: {
                                Label("Umbenennen", systemImage: "pencil")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
                .sheet(isPresented: $showAddTracks) {
                    PickTracksForPlaylistSheet(playlistID: playlist.id)
                        .environmentObject(store)
                }
                .alert("Playlist umbenennen", isPresented: $showRenameAlert) {
                    TextField("Name", text: $renameText)
                    Button("Abbrechen", role: .cancel) {}
                    Button("Speichern") {
                        store.renamePlaylist(id: playlist.id, newName: renameText)
                    }
                }
            } else {
                Text("Playlist nicht gefunden.")
                    .foregroundColor(SoundifyTheme.secondaryText)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PickTracksForPlaylistSheet: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss

    let playlistID: UUID

    private var existingIDs: Set<UUID> {
        let ids = store.playlists.first(where: { $0.id == playlistID })?.trackIDs ?? []
        return Set(ids)
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.tracks) { track in
                    let isAdded = existingIDs.contains(track.id)
                    Button {
                        if isAdded {
                            store.removeTrack(track.id, from: playlistID)
                        } else {
                            store.addTrack(track.id, to: playlistID)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            ArtworkView(
                                artworkURL: store.artworkURL(for: track),
                                gradientIndex: track.gradientIndex,
                                cornerRadius: 6
                            )
                            .frame(width: 44, height: 44)

                            VStack(alignment: .leading) {
                                Text(track.title)
                                    .foregroundColor(.white)
                                Text(track.artist)
                                    .font(.caption)
                                    .foregroundColor(SoundifyTheme.secondaryText)
                            }
                            Spacer()
                            Image(systemName: isAdded ? "checkmark.circle.fill" : "plus.circle")
                                .foregroundColor(isAdded ? SoundifyTheme.accent : SoundifyTheme.secondaryText)
                        }
                    }
                }
            }
            .navigationTitle("Sounds auswählen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
