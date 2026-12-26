import SwiftUI

struct TrackRowView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager

    let track: SoundTrack
    var contextTracks: [SoundTrack]? = nil
    var onRemoveFromPlaylist: (() -> Void)? = nil

    @State private var showAddToPlaylist = false
    @State private var showEditSheet = false
    @State private var editTitle = ""
    @State private var editArtist = ""

    private var isCurrent: Bool {
        player.currentTrack?.id == track.id
    }

    var body: some View {
        HStack(spacing: 12) {
            ArtworkView(
                artworkURL: store.artworkURL(for: track),
                gradientIndex: track.gradientIndex,
                cornerRadius: 6
            )
            .frame(width: 50, height: 50)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    if isCurrent && player.isPlaying {
                        Image(systemName: "waveform")
                            .font(.caption.bold())
                            .foregroundColor(SoundifyTheme.accent)
                    }
                    Text(track.title)
                        .font(.body.weight(.semibold))
                        .foregroundColor(isCurrent ? SoundifyTheme.accent : .white)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    Text(track.artist)
                        .font(.caption)
                        .foregroundColor(SoundifyTheme.secondaryText)
                        .lineLimit(1)

                    if track.duration > 0 {
                        Text("•")
                            .font(.caption)
                            .foregroundColor(SoundifyTheme.secondaryText)
                        Text(SoundifyTheme.formatTime(track.duration))
                            .font(.caption)
                            .foregroundColor(SoundifyTheme.secondaryText)
                    }
                }
            }

            Spacer()

            Button {
                store.toggleLike(trackID: track.id)
                player.syncCurrentTrackMetadata(from: store)
            } label: {
                Image(systemName: track.isLiked ? "heart.fill" : "heart")
                    .foregroundColor(track.isLiked ? SoundifyTheme.accent : SoundifyTheme.secondaryText)
                    .font(.system(size: 16))
                    .padding(6)
            }
            .buttonStyle(.plain)

            Menu {
                Button {
                    player.play(track: track, in: contextTracks ?? store.tracks)
                } label: {
                    Label("Jetzt abspielen", systemImage: "play.fill")
                }

                Button {
                    player.addToQueue(track)
                } label: {
                    Label("Zur Warteschlange", systemImage: "text.badge.plus")
                }

                Button {
                    showAddToPlaylist = true
                } label: {
                    Label("Zu Playlist hinzufügen", systemImage: "music.note.list")
                }

                Button {
                    editTitle = track.title
                    editArtist = track.artist
                    showEditSheet = true
                } label: {
                    Label("Titel / Artist bearbeiten", systemImage: "pencil")
                }

                ShareLink(item: store.audioURL(for: track)) {
                    Label("Audio teilen / exportieren", systemImage: "square.and.arrow.up")
                }

                if let onRemoveFromPlaylist {
                    Divider()
                    Button(role: .destructive) {
                        onRemoveFromPlaylist()
                    } label: {
                        Label("Aus Playlist entfernen", systemImage: "minus.circle")
                    }
                }

                Divider()
                Button(role: .destructive) {
                    if player.currentTrack?.id == track.id {
                        player.pause()
                    }
                    store.deleteTrack(track)
                } label: {
                    Label("Sound löschen", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundColor(SoundifyTheme.secondaryText)
                    .padding(8)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            player.play(track: track, in: contextTracks ?? store.tracks)
        }
        .sheet(isPresented: $showAddToPlaylist) {
            AddToPlaylistSheet(trackID: track.id)
                .environmentObject(store)
        }
        .alert("Sound bearbeiten", isPresented: $showEditSheet) {
            TextField("Titel", text: $editTitle)
            TextField("Creator / Artist", text: $editArtist)
            Button("Abbrechen", role: .cancel) {}
            Button("Speichern") {
                store.updateTrackMetadata(id: track.id, title: editTitle, artist: editArtist)
                player.syncCurrentTrackMetadata(from: store)
            }
        }
    }
}

struct AddToPlaylistSheet: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss

    let trackID: UUID
    @State private var newPlaylistName = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Neue Playlist erstellen") {
                    HStack {
                        TextField("Playlist-Name...", text: $newPlaylistName)
                        Button("Erstellen") {
                            let created = store.createPlaylist(name: newPlaylistName, initialTrackID: trackID)
                            if !created.name.isEmpty {
                                dismiss()
                            }
                        }
                        .disabled(newPlaylistName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                if !store.playlists.isEmpty {
                    Section("Vorhandene Playlists") {
                        ForEach(store.playlists) { playlist in
                            Button {
                                store.addTrack(trackID, to: playlist.id)
                                dismiss()
                            } label: {
                                HStack {
                                    ArtworkView(
                                        artworkURL: nil,
                                        gradientIndex: playlist.gradientIndex,
                                        cornerRadius: 6,
                                        iconName: "music.note.list"
                                    )
                                    .frame(width: 40, height: 40)

                                    VStack(alignment: .leading) {
                                        Text(playlist.name)
                                            .foregroundColor(.white)
                                        Text("\(playlist.trackIDs.count) Sounds")
                                            .font(.caption)
                                            .foregroundColor(SoundifyTheme.secondaryText)
                                    }
                                    Spacer()
                                    if playlist.trackIDs.contains(trackID) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(SoundifyTheme.accent)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Zu Playlist hinzufügen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
