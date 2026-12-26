import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager
    @Binding var showImportSheet: Bool

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Guten Morgen"
        case 12..<18: return "Guten Tag"
        default: return "Guten Abend"
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                SoundifyTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header + Quick Import Button
                        HStack {
                            Text(greeting)
                                .font(.largeTitle.bold())
                                .foregroundColor(.white)
                            Spacer()
                            Button {
                                showImportSheet = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "plus")
                                    Text("Import")
                                }
                                .font(.subheadline.bold())
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(SoundifyTheme.accent)
                                .foregroundColor(.black)
                                .cornerRadius(20)
                            }
                        }

                        if store.tracks.isEmpty {
                            emptyStateCard
                        } else {
                            quickAccessGrid

                            if !store.recentlyPlayedTracks.isEmpty {
                                horizontalSection(
                                    title: "Zuletzt gespielt",
                                    tracks: Array(store.recentlyPlayedTracks.prefix(10))
                                )
                            }

                            if !store.playlists.isEmpty {
                                playlistsSection
                            }

                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("Alle gespeicherten Sounds")
                                        .font(.title3.bold())
                                        .foregroundColor(.white)
                                    Spacer()
                                    Button {
                                        player.playShuffled(tracks: store.tracks)
                                    } label: {
                                        Label("Shuffle", systemImage: "shuffle")
                                            .font(.caption.bold())
                                            .foregroundColor(SoundifyTheme.accent)
                                    }
                                }

                                LazyVStack(spacing: 10) {
                                    ForEach(store.recentlyAddedTracks) { track in
                                        TrackRowView(track: track, contextTracks: store.recentlyAddedTracks)
                                    }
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

    private var emptyStateCard: some View {
        VStack(spacing: 16) {
            Image(systemName: "music.note.house.fill")
                .font(.system(size: 56))
                .foregroundColor(SoundifyTheme.accent)

            Text("Noch keine Sounds gespeichert")
                .font(.title3.bold())
                .foregroundColor(.white)

            Text("Kopiere einen TikTok-Link oder wähle ein gespeichertes Video aus deinen Fotos, um deinen ersten Sound wie bei Spotify abzuspielen.")
                .font(.subheadline)
                .foregroundColor(SoundifyTheme.secondaryText)
                .multilineTextAlignment(.center)

            Button {
                showImportSheet = true
            } label: {
                Text("Ersten TikTok-Sound speichern")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(SoundifyTheme.accent)
                    .foregroundColor(.black)
                    .cornerRadius(25)
            }
            .padding(.top, 4)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(SoundifyTheme.surface)
        .cornerRadius(16)
    }

    private var quickAccessGrid: some View {
        let topTracks = Array(store.recentlyAddedTracks.prefix(6))
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(topTracks) { track in
                Button {
                    player.play(track: track, in: store.recentlyAddedTracks)
                } label: {
                    HStack(spacing: 10) {
                        ArtworkView(
                            artworkURL: store.artworkURL(for: track),
                            gradientIndex: track.gradientIndex,
                            cornerRadius: 0
                        )
                        .frame(width: 54, height: 54)

                        Text(track.title)
                            .font(.caption.bold())
                            .foregroundColor(player.currentTrack?.id == track.id ? SoundifyTheme.accent : .white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: 4)
                    }
                    .frame(height: 54)
                    .background(SoundifyTheme.card)
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func horizontalSection(title: String, tracks: [SoundTrack]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.bold())
                .foregroundColor(.white)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(tracks) { track in
                        Button {
                            player.play(track: track, in: tracks)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                ArtworkView(
                                    artworkURL: store.artworkURL(for: track),
                                    gradientIndex: track.gradientIndex,
                                    cornerRadius: 8
                                )
                                .frame(width: 136, height: 136)

                                Text(track.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)

                                Text(track.artist)
                                    .font(.caption)
                                    .foregroundColor(SoundifyTheme.secondaryText)
                                    .lineLimit(1)
                            }
                            .frame(width: 136)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var playlistsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Deine Playlists")
                .font(.title3.bold())
                .foregroundColor(.white)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(store.playlists) { playlist in
                        NavigationLink {
                            PlaylistDetailView(playlistID: playlist.id)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                ArtworkView(
                                    artworkURL: nil,
                                    gradientIndex: playlist.gradientIndex,
                                    cornerRadius: 8,
                                    iconName: "music.note.list"
                                )
                                .frame(width: 136, height: 136)

                                Text(playlist.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)

                                Text("\(playlist.trackIDs.count) Sounds")
                                    .font(.caption)
                                    .foregroundColor(SoundifyTheme.secondaryText)
                            }
                            .frame(width: 136)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
