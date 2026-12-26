import SwiftUI

struct MiniPlayerView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager

    var body: some View {
        if let track = player.currentTrack {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    ArtworkView(
                        artworkURL: store.artworkURL(for: track),
                        gradientIndex: track.gradientIndex,
                        cornerRadius: 6
                    )
                    .frame(width: 42, height: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Text(track.artist)
                            .font(.caption)
                            .foregroundColor(SoundifyTheme.secondaryText)
                            .lineLimit(1)
                    }

                    Spacer()

                    Button {
                        store.toggleLike(trackID: track.id)
                        player.syncCurrentTrackMetadata(from: store)
                    } label: {
                        let liked = store.tracks.first(where: { $0.id == track.id })?.isLiked ?? track.isLiked
                        Image(systemName: liked ? "heart.fill" : "heart")
                            .foregroundColor(liked ? SoundifyTheme.accent : .white)
                            .font(.system(size: 18))
                    }
                    .buttonStyle(.plain)

                    Button {
                        player.togglePlayPause()
                    } label: {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .foregroundColor(.white)
                            .font(.system(size: 20))
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

                GeometryReader { geo in
                    let progress = player.duration > 0 ? min(1, max(0, player.currentTime / player.duration)) : 0
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.white.opacity(0.15))
                        Rectangle()
                            .fill(SoundifyTheme.accent)
                            .frame(width: geo.size.width * progress)
                    }
                }
                .frame(height: 2)
            }
            .background(SoundifyTheme.card)
            .cornerRadius(10)
            .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
            .onTapGesture {
                player.isFullPlayerPresented = true
            }
        }
    }
}
