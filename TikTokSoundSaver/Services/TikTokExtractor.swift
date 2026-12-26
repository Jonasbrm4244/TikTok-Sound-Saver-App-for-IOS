import AVFoundation
import Foundation
import UIKit

enum ExtractorError: LocalizedError {
    case invalidURL
    case networkError(String)
    case apiError(String)
    case noAudioTrack
    case exportFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Bitte gib einen gültigen TikTok-Link ein."
        case .networkError(let msg):
            return "Netzwerkfehler: \(msg)"
        case .apiError(let msg):
            return "TikTok-Sound konnte nicht geladen werden: \(msg)"
        case .noAudioTrack:
            return "In dieser Datei wurde keine Audiospur gefunden."
        case .exportFailed(let msg):
            return "Audio-Extraktion fehlgeschlagen: \(msg)"
        }
    }
}

private struct TikWMResponse: Decodable {
    let code: Int
    let msg: String?
    let data: TikWMData?
}

private struct TikWMData: Decodable {
    let title: String?
    let cover: String?
    let play: String?
    let music: String?
    let music_info: TikWMMusicInfo?
    let author: TikWMAuthor?
}

private struct TikWMMusicInfo: Decodable {
    let title: String?
    let author: String?
    let cover: String?
}

private struct TikWMAuthor: Decodable {
    let nickname: String?
    let unique_id: String?
}

private struct TikWMMusicResponse: Decodable {
    let code: Int
    let msg: String?
    let data: TikWMMusicDetail?
}

private struct TikWMMusicDetail: Decodable {
    let id: String?
    let title: String?
    let play: String?
    let cover: String?
    let author: String?
    let duration: TimeInterval?
}

@MainActor
final class TikTokExtractor: ObservableObject {
    @Published var isProcessing = false
    @Published var statusMessage = ""

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 120
        return URLSession(configuration: config)
    }()

    func isValidTikTokURL(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), let host = url.host?.lowercased() else {
            return false
        }
        return host.contains("tiktok.com")
    }

    func extractFirstTikTokURL(from text: String) -> String? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let range = NSRange(text.startIndex..., in: text)
        let matches = detector?.matches(in: text, options: [], range: range) ?? []
        for match in matches {
            if let url = match.url, let host = url.host?.lowercased(), host.contains("tiktok.com") {
                return url.absoluteString
            }
        }
        return isValidTikTokURL(text) ? text.trimmingCharacters(in: .whitespacesAndNewlines) : nil
    }

    func importFromTikTokURL(
        _ rawInput: String,
        customTitle: String? = nil,
        customArtist: String? = nil,
        store: LibraryStore
    ) async throws -> SoundTrack {
        let trimmedInput = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let isNumericID = !trimmedInput.isEmpty && trimmedInput.allSatisfy(\.isNumber)

        guard isNumericID || extractFirstTikTokURL(from: rawInput) != nil else {
            throw ExtractorError.invalidURL
        }

        let cleanURL = isNumericID ? trimmedInput : (extractFirstTikTokURL(from: rawInput) ?? trimmedInput)

        isProcessing = true
        statusMessage = "Lade TikTok-Metadaten..."
        defer {
            isProcessing = false
            statusMessage = ""
        }

        // Resolve short links (e.g. vm.tiktok.com) to detect /music/ sound pages
        let resolvedURLString = isNumericID ? cleanURL : await resolveRedirectURL(cleanURL)
        let isMusicURL = isNumericID || resolvedURLString.lowercased().contains("/music/")

        if isMusicURL {
            return try await importFromMusicEndpoint(
                urlOrID: resolvedURLString,
                sourceURL: cleanURL,
                customTitle: customTitle,
                customArtist: customArtist,
                store: store
            )
        }

        do {
            return try await importFromVideoEndpoint(
                cleanURL: cleanURL,
                customTitle: customTitle,
                customArtist: customArtist,
                store: store
            )
        } catch {
            // Fallback to music endpoint in case a shortlink pointed to a sound without /music/ in path
            if let musicTrack = try? await importFromMusicEndpoint(
                urlOrID: resolvedURLString,
                sourceURL: cleanURL,
                customTitle: customTitle,
                customArtist: customArtist,
                store: store
            ) {
                return musicTrack
            }
            throw error
        }
    }

    private func resolveRedirectURL(_ urlString: String) async -> String {
        guard let url = URL(string: urlString),
              let host = url.host?.lowercased(),
              host.hasPrefix("vm.") || host.hasPrefix("vt.") else {
            return urlString
        }
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")
        if let (_, response) = try? await session.data(for: request),
           let finalURL = response.url?.absoluteString {
            return finalURL
        }
        return urlString
    }

    private func importFromMusicEndpoint(
        urlOrID: String,
        sourceURL: String,
        customTitle: String?,
        customArtist: String?,
        store: LibraryStore
    ) async throws -> SoundTrack {
        guard let encoded = urlOrID.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let apiURL = URL(string: "https://www.tikwm.com/api/music/info?url=\(encoded)") else {
            throw ExtractorError.invalidURL
        }

        var request = URLRequest(url: apiURL)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw ExtractorError.networkError(error.localizedDescription)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw ExtractorError.networkError("HTTP \(http.statusCode)")
        }

        let decoded: TikWMMusicResponse
        do {
            decoded = try JSONDecoder().decode(TikWMMusicResponse.self, from: data)
        } catch {
            throw ExtractorError.apiError("Unerwartete Antwort vom Sound-Server.")
        }

        guard decoded.code == 0, let musicData = decoded.data,
              let playString = musicData.play, let playURL = URL(string: playString) else {
            throw ExtractorError.apiError(decoded.msg ?? "TikTok-Sound nicht gefunden.")
        }

        let resolvedTitle = (customTitle?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
            ?? musicData.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? "TikTok Sound"

        let resolvedArtist = (customArtist?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
            ?? musicData.author?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? "TikTok Creator"

        let trackID = UUID()
        statusMessage = "Speichere TikTok-Sound..."
        let (tempAudioURL, _) = try await session.download(from: playURL)
        let fileName = "\(trackID.uuidString).mp3"
        let destination = store.audioDirectory.appendingPathComponent(fileName)
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.moveItem(at: tempAudioURL, to: destination)

        var savedArtworkFileName: String?
        if let coverString = musicData.cover, let coverURL = URL(string: coverString) {
            statusMessage = "Lade Cover..."
            if let (artData, _) = try? await session.data(from: coverURL),
               UIImage(data: artData) != nil {
                let artName = "\(trackID.uuidString).jpg"
                let artDest = store.artworkDirectory.appendingPathComponent(artName)
                try? artData.write(to: artDest)
                savedArtworkFileName = artName
            }
        }

        let measuredDuration = await loadDuration(for: destination)
        let duration = measuredDuration > 0 ? measuredDuration : (musicData.duration ?? 0)

        let track = SoundTrack(
            id: trackID,
            title: resolvedTitle,
            artist: resolvedArtist,
            audioFileName: fileName,
            artworkFileName: savedArtworkFileName,
            sourceURL: sourceURL,
            duration: duration
        )
        store.addTrack(track)
        return track
    }

    private func importFromVideoEndpoint(
        cleanURL: String,
        customTitle: String?,
        customArtist: String?,
        store: LibraryStore
    ) async throws -> SoundTrack {

        guard let encoded = cleanURL.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let apiURL = URL(string: "https://www.tikwm.com/api/?url=\(encoded)") else {
            throw ExtractorError.invalidURL
        }

        var request = URLRequest(url: apiURL)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw ExtractorError.networkError(error.localizedDescription)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw ExtractorError.networkError("HTTP \(http.statusCode)")
        }

        let decoded: TikWMResponse
        do {
            decoded = try JSONDecoder().decode(TikWMResponse.self, from: data)
        } catch {
            throw ExtractorError.apiError("Unerwartete Antwort vom Server.")
        }

        guard decoded.code == 0, let info = decoded.data else {
            throw ExtractorError.apiError(decoded.msg ?? "Video nicht gefunden oder privat.")
        }

        let resolvedTitle: String = {
            if let custom = customTitle?.trimmingCharacters(in: .whitespacesAndNewlines), !custom.isEmpty {
                return custom
            }
            if let musicTitle = info.music_info?.title?.trimmingCharacters(in: .whitespacesAndNewlines), !musicTitle.isEmpty {
                return musicTitle
            }
            if let videoTitle = info.title?.trimmingCharacters(in: .whitespacesAndNewlines), !videoTitle.isEmpty {
                return String(videoTitle.prefix(60))
            }
            return "TikTok Sound"
        }()

        let resolvedArtist: String = {
            if let custom = customArtist?.trimmingCharacters(in: .whitespacesAndNewlines), !custom.isEmpty {
                return custom
            }
            if let musicAuthor = info.music_info?.author?.trimmingCharacters(in: .whitespacesAndNewlines), !musicAuthor.isEmpty {
                return musicAuthor
            }
            if let nickname = info.author?.nickname?.trimmingCharacters(in: .whitespacesAndNewlines), !nickname.isEmpty {
                return nickname
            }
            return "TikTok Creator"
        }()

        let trackID = UUID()
        var savedAudioFileName: String?

        // Prefer direct music MP3 URL when available
        if let musicURLString = info.music, let musicURL = URL(string: musicURLString) {
            statusMessage = "Speichere Sound..."
            do {
                let (tempAudioURL, _) = try await session.download(from: musicURL)
                let fileName = "\(trackID.uuidString).mp3"
                let destination = store.audioDirectory.appendingPathComponent(fileName)
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.moveItem(at: tempAudioURL, to: destination)
                savedAudioFileName = fileName
            } catch {
                // Fallback to video audio extraction below
                savedAudioFileName = nil
            }
        }

        // Fallback: download video and extract audio track
        if savedAudioFileName == nil {
            guard let playURLString = info.play, let playURL = URL(string: playURLString) else {
                throw ExtractorError.apiError("Keine Audio- oder Video-URL verfügbar.")
            }
            statusMessage = "Extrahiere Audio aus Video..."
            let (tempVideoURL, _) = try await session.download(from: playURL)
            let localTempVideo = FileManager.default.temporaryDirectory.appendingPathComponent("\(trackID.uuidString).mp4")
            try? FileManager.default.removeItem(at: localTempVideo)
            try FileManager.default.moveItem(at: tempVideoURL, to: localTempVideo)
            defer { try? FileManager.default.removeItem(at: localTempVideo) }

            let fileName = "\(trackID.uuidString).m4a"
            let destination = store.audioDirectory.appendingPathComponent(fileName)
            try await extractAudio(from: localTempVideo, to: destination)
            savedAudioFileName = fileName
        }

        guard let finalAudioFileName = savedAudioFileName else {
            throw ExtractorError.exportFailed("Audio konnte nicht gespeichert werden.")
        }

        // Download artwork cover if available
        var savedArtworkFileName: String?
        let coverString = info.music_info?.cover ?? info.cover
        if let coverString, let coverURL = URL(string: coverString) {
            statusMessage = "Lade Cover..."
            if let (artData, _) = try? await session.data(from: coverURL),
               UIImage(data: artData) != nil {
                let artName = "\(trackID.uuidString).jpg"
                let artDest = store.artworkDirectory.appendingPathComponent(artName)
                try? artData.write(to: artDest)
                savedArtworkFileName = artName
            }
        }

        let finalAudioURL = store.audioDirectory.appendingPathComponent(finalAudioFileName)
        let duration = await loadDuration(for: finalAudioURL)

        let track = SoundTrack(
            id: trackID,
            title: resolvedTitle,
            artist: resolvedArtist,
            audioFileName: finalAudioFileName,
            artworkFileName: savedArtworkFileName,
            sourceURL: cleanURL,
            duration: duration
        )
        store.addTrack(track)
        return track
    }

    func importFromLocalFile(
        _ fileURL: URL,
        title: String? = nil,
        artist: String? = nil,
        store: LibraryStore
    ) async throws -> SoundTrack {
        isProcessing = true
        statusMessage = "Importiere Datei..."
        defer {
            isProcessing = false
            statusMessage = ""
        }

        let didStartAccessing = fileURL.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                fileURL.stopAccessingSecurityScopedResource()
            }
        }

        let trackID = UUID()
        let ext = fileURL.pathExtension.lowercased()
        let audioExtensions = ["mp3", "m4a", "wav", "aac", "flac"]
        let finalFileName: String
        var artworkFileName: String?

        if audioExtensions.contains(ext) {
            finalFileName = "\(trackID.uuidString).\(ext)"
            let destination = store.audioDirectory.appendingPathComponent(finalFileName)
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.copyItem(at: fileURL, to: destination)
        } else {
            statusMessage = "Extrahiere Audio aus Video..."
            finalFileName = "\(trackID.uuidString).m4a"
            let destination = store.audioDirectory.appendingPathComponent(finalFileName)
            try await extractAudio(from: fileURL, to: destination)

            if let thumbData = await generateThumbnail(for: fileURL) {
                let artName = "\(trackID.uuidString).jpg"
                let artDest = store.artworkDirectory.appendingPathComponent(artName)
                try? thumbData.write(to: artDest)
                artworkFileName = artName
            }
        }

        let finalAudioURL = store.audioDirectory.appendingPathComponent(finalFileName)
        let duration = await loadDuration(for: finalAudioURL)

        let baseName = fileURL.deletingPathExtension().lastPathComponent
        let resolvedTitle = (title?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? baseName
        let resolvedArtist = (artist?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? "Lokaler Import"

        let track = SoundTrack(
            id: trackID,
            title: resolvedTitle,
            artist: resolvedArtist,
            audioFileName: finalFileName,
            artworkFileName: artworkFileName,
            sourceURL: nil,
            duration: duration
        )
        store.addTrack(track)
        return track
    }

    private func extractAudio(from videoURL: URL, to destinationURL: URL) async throws {
        let asset = AVURLAsset(url: videoURL)
        let audioTracks = try await asset.loadTracks(withMediaType: .audio)
        guard !audioTracks.isEmpty else {
            throw ExtractorError.noAudioTrack
        }

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try FileManager.default.removeItem(at: destinationURL)
        }

        guard let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw ExtractorError.exportFailed("ExportSession konnte nicht erstellt werden.")
        }

        exportSession.outputURL = destinationURL
        exportSession.outputFileType = .m4a
        exportSession.shouldOptimizeForNetworkUse = true

        await withCheckedContinuation { continuation in
            exportSession.exportAsynchronously {
                continuation.resume()
            }
        }

        if exportSession.status != .completed {
            throw ExtractorError.exportFailed(exportSession.error?.localizedDescription ?? "Unbekannter Fehler")
        }
    }

    private func loadDuration(for url: URL) async -> TimeInterval {
        let asset = AVURLAsset(url: url)
        do {
            let cmDuration = try await asset.load(.duration)
            let seconds = CMTimeGetSeconds(cmDuration)
            return seconds.isFinite && seconds > 0 ? seconds : 0
        } catch {
            return 0
        }
    }

    private func generateThumbnail(for videoURL: URL) async -> Data? {
        let asset = AVURLAsset(url: videoURL)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 600, height: 600)
        return await withCheckedContinuation { continuation in
            generator.generateCGImagesAsynchronously(forTimes: [NSValue(time: .zero)]) { _, cgImage, _, _, _ in
                if let cgImage {
                    let uiImage = UIImage(cgImage: cgImage)
                    continuation.resume(returning: uiImage.jpegData(compressionQuality: 0.85))
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}
