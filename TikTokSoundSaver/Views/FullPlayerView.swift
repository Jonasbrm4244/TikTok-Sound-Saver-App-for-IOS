import SwiftUI

struct FullPlayerView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager
    @Environment(\.dismiss) private var dismiss

    @State private var isSeeking = false
    @State private var seekValue: TimeInterval = 0
    @State private var showQueue = false
    @State private var showAddToPlaylist = false

    private var activeTrack: SoundTrack? {
        guard let current = player.currentTrack else { return nil }
        return store.tracks.first(where: { $0.id == current.id }) ?? current
    }

    var body: some View {
        ZStack {
            if let track = activeTrack {
                LinearGradient(
                    colors: [
                        SoundifyTheme.gradients[abs(track.gradientIndex) % SoundifyTheme.gradients.count][0].opacity(0.45),
                        SoundifyTheme.background,
                        SoundifyTheme.background
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 22) {
                    // Top Bar
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.down")
                                .font(.title3.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(8)
                        }

                        Spacer()

                        VStack(spacing: 2) {
                            Text("WIEDERGABE")
                                .font(.caption2.weight(.bold))
                                .tracking(1.2)
                                .foregroundColor(SoundifyTheme.secondaryText)
                            Text("TTSavely Bibliothek")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.white)
                        }

                        Spacer()

                        Menu {
                            Button {
                                showAddToPlaylist = true
                            } label: {
                                Label("Zu Playlist hinzufügen", systemImage: "music.note.list")
                            }

                            ShareLink(item: store.audioURL(for: track)) {
                                Label("Audio teilen", systemImage: "square.and.arrow.up")
                            }

                            Menu("Geschwindigkeit (\(String(format: "%.2gx", player.playbackRate)))") {
                                ForEach([Float(0.75), 1.0, 1.25, 1.5, 2.0], id: \.self) { rate in
                                    Button {
                                        player.setPlaybackRate(rate)
                                    } label: {
                                        HStack {
                                            Text("\(String(format: "%.2gx", rate))")
                                            if player.playbackRate == rate {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.title3)
                                .foregroundColor(.white)
                                .padding(8)
                        }
                    }

                    Spacer()

                    // Large Artwork
                    ArtworkView(
                        artworkURL: store.artworkURL(for: track),
                        gradientIndex: track.gradientIndex,
                        cornerRadius: 16
                    )
                    .frame(maxWidth: 320, maxHeight: 320)
                    .aspectRatio(1, contentMode: .fit)
                    .shadow(color: .black.opacity(0.5), radius: 24, y: 12)

                    Spacer()

                    // Track Info + Like
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(track.title)
                                .font(.title2.bold())
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Text(track.artist)
                                .font(.body)
                                .foregroundColor(SoundifyTheme.secondaryText)
                                .lineLimit(1)
                        }

                        Spacer()

                        Button {
                            store.toggleLike(trackID: track.id)
                            player.syncCurrentTrackMetadata(from: store)
                        } label: {
                            Image(systemName: track.isLiked ? "heart.fill" : "heart")
                                .font(.title2)
                                .foregroundColor(track.isLiked ? SoundifyTheme.accent : .white)
                        }
                    }

                    // Progress Scrubber
                    VStack(spacing: 6) {
                        Slider(
                            value: Binding(
                                get: { isSeeking ? seekValue : player.currentTime },
                                set: { newVal in
                                    isSeeking = true
                                    seekValue = newVal
                                }
                            ),
                            in: 0...max(player.duration, 1),
                            onEditingChanged: { editing in
                                if !editing {
                                    player.seek(to: seekValue)
                                    isSeeking = false
                                }
                            }
                        )
                        .tint(.white)

                        HStack {
                            Text(SoundifyTheme.formatTime(isSeeking ? seekValue : player.currentTime))
                            Spacer()
                            Text(SoundifyTheme.formatTime(player.duration))
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundColor(SoundifyTheme.secondaryText)
                    }

                    // Main Playback Controls
                    HStack(spacing: 28) {
                        Button {
                            player.toggleShuffle()
                        } label: {
                            Image(systemName: "shuffle")
                                .font(.title3)
                                .foregroundColor(player.isShuffleEnabled ? SoundifyTheme.accent : .white)
                        }

                        Button {
                            player.playPrevious()
                        } label: {
                            Image(systemName: "backward.end.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.white)
                        }

                        Button {
                            player.togglePlayPause()
                        } label: {
                            Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                .font(.system(size: 68))
                                .foregroundColor(.white)
                        }

                        Button {
                            player.playNext()
                        } label: {
                            Image(systemName: "forward.end.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.white)
                        }

                        Button {
                            player.cycleRepeatMode()
                        } label: {
                            Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                                .font(.title3)
                                .foregroundColor(player.repeatMode == .off ? .white : SoundifyTheme.accent)
                        }
                    }

                    // Bottom Action Bar
                    HStack {
                        Button {
                            showQueue = true
                        } label: {
                            Label("Warteschlange", systemImage: "list.bullet")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(SoundifyTheme.secondaryText)
                        }

                        Spacer()

                        if player.playbackRate != 1.0 {
                            Text("\(String(format: "%.2gx", player.playbackRate))")
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(SoundifyTheme.card)
                                .cornerRadius(6)
                                .foregroundColor(SoundifyTheme.accent)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
                .sheet(isPresented: $showQueue) {
                    QueueSheetView()
                        .environmentObject(store)
                        .environmentObject(player)
                }
                .sheet(isPresented: $showAddToPlaylist) {
                    AddToPlaylistSheet(trackID: track.id)
                        .environmentObject(store)
                }
            } else {
                SoundifyTheme.background.ignoresSafeArea()
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct QueueSheetView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let current = player.currentTrack {
                    Section("Läuft gerade") {
                        TrackRowView(track: current, contextTracks: player.queue)
                    }
                }

                let upNext = Array(player.queue.dropFirst(min(player.currentIndex + 1, player.queue.count)))
                if !upNext.isEmpty {
                    Section("Als Nächstes") {
                        ForEach(upNext) { track in
                            TrackRowView(track: track, contextTracks: player.queue)
                        }
                    }
                }
            }
            .navigationTitle("Warteschlange")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
