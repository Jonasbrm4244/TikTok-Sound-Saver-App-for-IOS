import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct MovieTransferable: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("\(UUID().uuidString).\(received.file.pathExtension.isEmpty ? "mp4" : received.file.pathExtension)")
            if FileManager.default.fileExists(atPath: tempURL.path) {
                try FileManager.default.removeItem(at: tempURL)
            }
            try FileManager.default.copyItem(at: received.file, to: tempURL)
            return Self(url: tempURL)
        }
    }
}

struct ImportSoundSheet: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var player: AudioPlayerManager
    @EnvironmentObject private var extractor: TikTokExtractor
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput = ""
    @State private var customTitle = ""
    @State private var customArtist = ""
    @State private var clipboardURL: String?
    @State private var errorMessage: String?
    @State private var showFileImporter = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var playAfterImport = true

    var body: some View {
        NavigationStack {
            ZStack {
                SoundifyTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // TikTok Link Card
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Image(systemName: "link.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(SoundifyTheme.accent)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("TikTok-Link importieren")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    Text("Funktioniert mit Video-Links UND direkten Sound-Links aus deinen TikTok-Favoriten.")
                                        .font(.caption)
                                        .foregroundColor(SoundifyTheme.secondaryText)
                                }
                            }

                            if let clipboardURL {
                                Button {
                                    urlInput = clipboardURL
                                } label: {
                                    HStack {
                                        Image(systemName: "doc.on.clipboard.fill")
                                        Text("Link aus Zwischenablage einfügen")
                                            .lineLimit(1)
                                        Spacer()
                                        Image(systemName: "arrow.down.circle.fill")
                                    }
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(SoundifyTheme.accent)
                                    .padding(10)
                                    .background(SoundifyTheme.accent.opacity(0.15))
                                    .cornerRadius(8)
                                }
                            }

                            TextField("https://vm.tiktok.com/...", text: $urlInput)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .keyboardType(.URL)
                                .padding(12)
                                .background(SoundifyTheme.card)
                                .cornerRadius(10)
                                .foregroundColor(.white)

                            TextField("Titel (optional)", text: $customTitle)
                                .padding(12)
                                .background(SoundifyTheme.card)
                                .cornerRadius(10)
                                .foregroundColor(.white)

                            TextField("Creator / Artist (optional)", text: $customArtist)
                                .padding(12)
                                .background(SoundifyTheme.card)
                                .cornerRadius(10)
                                .foregroundColor(.white)

                            Toggle("Direkt nach dem Speichern abspielen", isOn: $playAfterImport)
                                .tint(SoundifyTheme.accent)
                                .foregroundColor(.white)
                                .font(.subheadline)

                            Button {
                                Task { await handleTikTokImport() }
                            } label: {
                                HStack {
                                    if extractor.isProcessing {
                                        ProgressView()
                                            .tint(.black)
                                    } else {
                                        Image(systemName: "arrow.down.to.line.circle.fill")
                                    }
                                    Text(extractor.isProcessing ? extractor.statusMessage : "Sound speichern")
                                        .fontWeight(.bold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(urlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || extractor.isProcessing ? Color.gray.opacity(0.4) : SoundifyTheme.accent)
                                .foregroundColor(.black)
                                .cornerRadius(25)
                            }
                            .disabled(urlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || extractor.isProcessing)
                        }
                        .padding()
                        .background(SoundifyTheme.surface)
                        .cornerRadius(14)

                        // Alternative: Local Video / Audio Import
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Oder aus Gerät importieren")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("Wähle ein gespeichertes TikTok-Video aus deinen Fotos oder eine Audio-/Videodatei aus der Dateien-App.")
                                .font(.caption)
                                .foregroundColor(SoundifyTheme.secondaryText)

                            HStack(spacing: 12) {
                                PhotosPicker(selection: $selectedPhotoItem, matching: .videos) {
                                    Label("Aus Fotos", systemImage: "photo.on.rectangle")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(SoundifyTheme.card)
                                        .foregroundColor(.white)
                                        .cornerRadius(10)
                                }
                                .disabled(extractor.isProcessing)

                                Button {
                                    showFileImporter = true
                                } label: {
                                    Label("Aus Dateien", systemImage: "folder")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(SoundifyTheme.card)
                                        .foregroundColor(.white)
                                        .cornerRadius(10)
                                }
                                .disabled(extractor.isProcessing)
                            }
                        }
                        .padding()
                        .background(SoundifyTheme.surface)
                        .cornerRadius(14)

                        if let errorMessage {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.red)
                                Text(errorMessage)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.15))
                            .cornerRadius(10)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Sound hinzufügen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
            }
            .onAppear {
                if let pasted = UIPasteboard.general.string,
                   let found = extractor.extractFirstTikTokURL(from: pasted) {
                    clipboardURL = found
                    if urlInput.isEmpty {
                        urlInput = found
                    }
                }
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.audio, .movie, .mpeg4Movie],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    if let first = urls.first {
                        Task { await handleLocalFileImport(first) }
                    }
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
            .onChange(of: selectedPhotoItem) { newItem in
                guard let newItem else { return }
                Task { await handlePhotoImport(newItem) }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func handleTikTokImport() async {
        errorMessage = nil
        do {
            let track = try await extractor.importFromTikTokURL(
                urlInput,
                customTitle: customTitle,
                customArtist: customArtist,
                store: store
            )
            if playAfterImport {
                player.play(track: track, in: store.tracks)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func handleLocalFileImport(_ url: URL) async {
        errorMessage = nil
        do {
            let track = try await extractor.importFromLocalFile(
                url,
                title: customTitle,
                artist: customArtist,
                store: store
            )
            if playAfterImport {
                player.play(track: track, in: store.tracks)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func handlePhotoImport(_ item: PhotosPickerItem) async {
        errorMessage = nil
        do {
            guard let movie = try await item.loadTransferable(type: MovieTransferable.self) else {
                errorMessage = "Video konnte nicht aus der Mediathek geladen werden."
                return
            }
            defer { try? FileManager.default.removeItem(at: movie.url) }
            let track = try await extractor.importFromLocalFile(
                movie.url,
                title: customTitle.isEmpty ? "TikTok Video Sound" : customTitle,
                artist: customArtist.isEmpty ? "Foto-Import" : customArtist,
                store: store
            )
            if playAfterImport {
                player.play(track: track, in: store.tracks)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
