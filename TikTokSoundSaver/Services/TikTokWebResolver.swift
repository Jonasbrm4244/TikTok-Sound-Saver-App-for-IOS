import Foundation
import WebKit

struct ResolvedTikTokSound {
    let directAudioURL: String?
    let fallbackVideoURL: String?
    let title: String?
    let author: String?
    let coverURL: String?
}

@MainActor
final class TikTokWebResolver: NSObject, WKNavigationDelegate {
    private var webView: WKWebView?
    private var continuation: CheckedContinuation<ResolvedTikTokSound, Error>?
    private var timeoutTask: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?

    func resolveSoundPage(url: URL) async throws -> ResolvedTikTokSound {
        // Cancel any previous run
        cleanup()

        return try await withCheckedThrowingContinuation { cont in
            self.continuation = cont

            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()
            let wv = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844), configuration: config)
            wv.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
            wv.navigationDelegate = self
            self.webView = wv

            let request = URLRequest(url: url, timeoutInterval: 15)
            wv.load(request)

            timeoutTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 14_000_000_000)
                guard let self else { return }
                self.finish(with: .failure(ExtractorError.apiError("Zeitüberschreitung beim Laden der TikTok-Sound-Seite.")))
            }

            startPolling()
        }
    }

    private func startPolling() {
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 700_000_000)
                guard let self, let wv = self.webView, self.continuation != nil else { break }
                if let resolved = await self.inspectPage(wv) {
                    if resolved.directAudioURL != nil || resolved.fallbackVideoURL != nil {
                        self.finish(with: .success(resolved))
                        break
                    }
                }
            }
        }
    }

    private func inspectPage(_ wv: WKWebView) async -> ResolvedTikTokSound? {
        let js = """
        (function() {
            var result = { audio: null, video: null, title: null, author: null, cover: null };
            try {
                var rehydration = document.getElementById('__UNIVERSAL_DATA_FOR_REHYDRATION__');
                if (rehydration && rehydration.textContent) {
                    var data = JSON.parse(rehydration.textContent);
                    var scope = data['__DEFAULT_SCOPE__'] || {};
                    var detail = scope['webapp.music-detail'];
                    if (detail && detail.musicInfo && detail.musicInfo.music) {
                        var m = detail.musicInfo.music;
                        result.audio = m.playUrl || null;
                        result.title = m.title || null;
                        result.author = m.authorName || null;
                        result.cover = m.coverLarge || m.coverMedium || null;
                    }
                }
            } catch (e) {}

            if (!result.audio) {
                var audioEl = document.querySelector('audio');
                if (audioEl && audioEl.src && audioEl.src.startsWith('http')) {
                    result.audio = audioEl.src;
                }
            }

            var videoLink = document.querySelector('a[href*="/video/"]');
            if (videoLink && videoLink.href) {
                result.video = videoLink.href;
            }

            return JSON.stringify(result);
        })();
        """

        guard let raw = try? await wv.evaluateJavaScript(js) as? String,
              let data = raw.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        let audio = dict["audio"] as? String
        let video = dict["video"] as? String
        let title = dict["title"] as? String
        let author = dict["author"] as? String
        let cover = dict["cover"] as? String

        if audio != nil || video != nil {
            return ResolvedTikTokSound(
                directAudioURL: audio,
                fallbackVideoURL: video,
                title: title,
                author: author,
                coverURL: cover
            )
        }
        return nil
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        // Ignore cancellation errors if we already resolved
        let nsError = error as NSError
        if nsError.code == NSURLErrorCancelled { return }
        finish(with: .failure(ExtractorError.networkError(error.localizedDescription)))
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let nsError = error as NSError
        if nsError.code == NSURLErrorCancelled { return }
        finish(with: .failure(ExtractorError.networkError(error.localizedDescription)))
    }

    private func finish(with result: Result<ResolvedTikTokSound, Error>) {
        guard let cont = continuation else { return }
        continuation = nil
        cleanup()
        cont.resume(with: result)
    }

    private func cleanup() {
        timeoutTask?.cancel()
        timeoutTask = nil
        pollTask?.cancel()
        pollTask = nil
        webView?.stopLoading()
        webView?.navigationDelegate = nil
        webView = nil
    }
}
