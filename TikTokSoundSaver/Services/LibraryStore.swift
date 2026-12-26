import Foundation
import SwiftUI

@MainActor
final class LibraryStore: ObservableObject {
    @Published var tracks: [SoundTrack] = []
    @Published var playlists: [Playlist] = []

    private let fileManager = FileManager.default
    private let encoder: JSONEncoder = {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted]
        return enc
    }()
    private let decoder: JSONDecoder = {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return dec
    }()

    var documentsDirectory: URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    var audioDirectory: URL {
        documentsDirectory.appendingPathComponent("Audio", isDirectory: true)
    }

    var artworkDirectory: URL {
        documentsDirectory.appendingPathComponent("Artwork", isDirectory: true)
    }

    private var libraryFileURL: URL {
        documentsDirectory.appendingPathComponent("library.json")
    }

    private struct LibrarySnapshot: Codable {
        var tracks: [SoundTrack]
        var playlists: [Playlist]
    }

    init() {
        createDirectoriesIfNeeded()
        load()
    }

    private func createDirectoriesIfNeeded() {
        try? fileManager.createDirectory(at: audioDirectory, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: artworkDirectory, withIntermediateDirectories: true)
    }

    func audioURL(for track: SoundTrack) -> URL {
        audioDirectory.appendingPathComponent(track.audioFileName)
    }

    func artworkURL(for track: SoundTrack) -> URL? {
        guard let name = track.artworkFileName else { return nil }
        return artworkDirectory.appendingPathComponent(name)
    }

    var likedTracks: [SoundTrack] {
        tracks.filter { $0.isLiked }
    }

    var recentlyPlayedTracks: [SoundTrack] {
        tracks
            .filter { $0.lastPlayedAt != nil }
            .sorted { ($0.lastPlayedAt ?? .distantPast) > ($1.lastPlayedAt ?? .distantPast) }
    }

    var recentlyAddedTracks: [SoundTrack] {
        tracks.sorted { $0.dateAdded > $1.dateAdded }
    }

    func tracks(for playlist: Playlist) -> [SoundTrack] {
        let lookup = Dictionary(uniqueKeysWithValues: tracks.map { ($0.id, $0) })
        return playlist.trackIDs.compactMap { lookup[$0] }
    }

    func addTrack(_ track: SoundTrack) {
        tracks.insert(track, at: 0)
        save()
    }

    func updateTrackMetadata(id: UUID, title: String, artist: String) {
        guard let index = tracks.firstIndex(where: { $0.id == id }) else { return }
        tracks[index].title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        tracks[index].artist = artist.trimmingCharacters(in: .whitespacesAndNewlines)
        save()
    }

    func toggleLike(trackID: UUID) {
        guard let index = tracks.firstIndex(where: { $0.id == trackID }) else { return }
        tracks[index].isLiked.toggle()
        save()
    }

    func recordPlay(trackID: UUID) {
        guard let index = tracks.firstIndex(where: { $0.id == trackID }) else { return }
        tracks[index].playCount += 1
        tracks[index].lastPlayedAt = Date()
        save()
    }

    func deleteTrack(_ track: SoundTrack) {
        let audioFile = audioURL(for: track)
        try? fileManager.removeItem(at: audioFile)
        if let artFile = artworkURL(for: track) {
            try? fileManager.removeItem(at: artFile)
        }
        tracks.removeAll { $0.id == track.id }
        for index in playlists.indices {
            playlists[index].trackIDs.removeAll { $0 == track.id }
        }
        save()
    }

    func createPlaylist(name: String, description: String = "", initialTrackID: UUID? = nil) -> Playlist {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let playlist = Playlist(
            name: trimmed.isEmpty ? "Neue Playlist" : trimmed,
            descriptionText: description.trimmingCharacters(in: .whitespacesAndNewlines),
            trackIDs: initialTrackID.map { [$0] } ?? []
        )
        playlists.insert(playlist, at: 0)
        save()
        return playlist
    }

    func deletePlaylist(_ playlist: Playlist) {
        playlists.removeAll { $0.id == playlist.id }
        save()
    }

    func renamePlaylist(id: UUID, newName: String, newDescription: String? = nil) {
        guard let index = playlists.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            playlists[index].name = trimmed
        }
        if let newDescription {
            playlists[index].descriptionText = newDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        save()
    }

    func addTrack(_ trackID: UUID, to playlistID: UUID) {
        guard let index = playlists.firstIndex(where: { $0.id == playlistID }) else { return }
        if !playlists[index].trackIDs.contains(trackID) {
            playlists[index].trackIDs.append(trackID)
            save()
        }
    }

    func removeTrack(_ trackID: UUID, from playlistID: UUID) {
        guard let index = playlists.firstIndex(where: { $0.id == playlistID }) else { return }
        playlists[index].trackIDs.removeAll { $0 == trackID }
        save()
    }

    func moveTracks(in playlistID: UUID, from source: IndexSet, to destination: Int) {
        guard let index = playlists.firstIndex(where: { $0.id == playlistID }) else { return }
        playlists[index].trackIDs.move(fromOffsets: source, toOffset: destination)
        save()
    }

    func save() {
        let snapshot = LibrarySnapshot(tracks: tracks, playlists: playlists)
        do {
            let data = try encoder.encode(snapshot)
            try data.write(to: libraryFileURL, options: [.atomic])
        } catch {
            print("Failed to save library: \(error)")
        }
    }

    func load() {
        guard fileManager.fileExists(atPath: libraryFileURL.path) else { return }
        do {
            let data = try Data(contentsOf: libraryFileURL)
            let snapshot = try decoder.decode(LibrarySnapshot.self, from: data)
            self.tracks = snapshot.tracks.filter {
                fileManager.fileExists(atPath: audioURL(for: $0).path)
            }
            self.playlists = snapshot.playlists
        } catch {
            print("Failed to load library: \(error)")
        }
    }
}
