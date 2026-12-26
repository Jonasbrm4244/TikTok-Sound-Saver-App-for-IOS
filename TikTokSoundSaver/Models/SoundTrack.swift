import Foundation

enum RepeatMode: String, Codable, CaseIterable {
    case off
    case all
    case one
}

struct SoundTrack: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var title: String
    var artist: String
    var audioFileName: String
    var artworkFileName: String?
    var sourceURL: String?
    var duration: TimeInterval
    var dateAdded: Date
    var isLiked: Bool
    var playCount: Int
    var lastPlayedAt: Date?
    var gradientIndex: Int

    init(
        id: UUID = UUID(),
        title: String,
        artist: String,
        audioFileName: String,
        artworkFileName: String? = nil,
        sourceURL: String? = nil,
        duration: TimeInterval = 0,
        dateAdded: Date = Date(),
        isLiked: Bool = false,
        playCount: Int = 0,
        lastPlayedAt: Date? = nil,
        gradientIndex: Int = Int.random(in: 0..<6)
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.audioFileName = audioFileName
        self.artworkFileName = artworkFileName
        self.sourceURL = sourceURL
        self.duration = duration
        self.dateAdded = dateAdded
        self.isLiked = isLiked
        self.playCount = playCount
        self.lastPlayedAt = lastPlayedAt
        self.gradientIndex = gradientIndex
    }
}

struct Playlist: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var name: String
    var descriptionText: String
    var trackIDs: [UUID]
    var dateCreated: Date
    var gradientIndex: Int

    init(
        id: UUID = UUID(),
        name: String,
        descriptionText: String = "",
        trackIDs: [UUID] = [],
        dateCreated: Date = Date(),
        gradientIndex: Int = Int.random(in: 0..<6)
    ) {
        self.id = id
        self.name = name
        self.descriptionText = descriptionText
        self.trackIDs = trackIDs
        self.dateCreated = dateCreated
        self.gradientIndex = gradientIndex
    }
}
