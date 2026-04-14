import WebKit

// ─── YouTubeOverlayView ───────────────────────────────────────────────────────
//
// A WKWebView subclass that loads a self-contained HTML page embedding the
// YouTube IFrame Player API. Events from the player are communicated back via
// WKScriptMessage handlers ("ytState", "ytError", "ytReady").
//
// Why not WKYTPlayerView?
//   - Requires an external CocoaPods dependency
//   - This pure WKWebView approach works identically and avoids extra deps
//
// Why youtube-nocookie.com?
//   - Reduced tracking, same playback capability
//
// ─────────────────────────────────────────────────────────────────────────────

protocol YouTubeOverlayViewDelegate: AnyObject {
    func youtubeView(_ view: YouTubeOverlayView, didChangeState code: Int)
    func youtubeView(_ view: YouTubeOverlayView, didReceiveError code: Int)
    func youtubeViewDidBecomeReady(_ view: YouTubeOverlayView)
}

final class YouTubeOverlayView: WKWebView {

    // MARK: - Properties

    weak var ytDelegate: YouTubeOverlayViewDelegate?
    private var isReady = false

    // MARK: - Init

    init(frame: CGRect) {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        // AirPlay support
        config.allowsAirPlayForMediaPlayback = true

        // Content controller for JS → Swift messages
        let contentController = WKUserContentController()
        config.userContentController = contentController

        // Preferences
        let prefs = WKWebpagePreferences()
        prefs.allowsContentJavaScript = true
        config.defaultWebpagePreferences = prefs

        super.init(frame: frame, configuration: config)

        // Wire up message handlers
        //  (weak proxy avoids retain cycle)
        let proxy = ScriptMessageProxy(delegate: self)
        contentController.add(proxy, name: "ytState")
        contentController.add(proxy, name: "ytError")
        contentController.add(proxy, name: "ytReady")
        contentController.add(proxy, name: "ytLog")

        backgroundColor = .black
        scrollView.isScrollEnabled = false
        scrollView.bounces = false
        if #available(iOS 11.0, *) {
            scrollView.contentInsetAdjustmentBehavior = .never
        }
        isOpaque = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    deinit {
        configuration.userContentController.removeAllScriptMessageHandlers()
    }

    // MARK: - Load

    func loadVideo(
        videoId: String,
        autoplay: Bool,
        muted: Bool,
        startSeconds: Int,
        showControls: Bool,
        loop: Bool
    ) {
        isReady = false
        let html = buildHTML(
            videoId: videoId,
            autoplay: autoplay,
            muted: muted,
            startSeconds: startSeconds,
            showControls: showControls,
            loop: loop
        )
        // Must load with a base URL so that YouTube IFrame API trusts the origin.
        // Using youtube-nocookie.com as the base URL (embedded player origin).
        // Alternatively use a local file URL — both work. We use about:blank base
        // with postMessage because IFrame API checks referrer, not origin for embed.
        loadHTMLString(html, baseURL: URL(string: "https://www.youtube-nocookie.com"))
    }

    // MARK: - Player Controls via JS

    func evaluatePlay() {
        evaluateJavaScript("if(player && player.playVideo) player.playVideo();", completionHandler: nil)
    }

    func evaluatePause() {
        evaluateJavaScript("if(player && player.pauseVideo) player.pauseVideo();", completionHandler: nil)
    }

    func evaluateSeek(to seconds: Double, allowSeekAhead: Bool) {
        evaluateJavaScript(
            "if(player && player.seekTo) player.seekTo(\(seconds), \(allowSeekAhead));",
            completionHandler: nil
        )
    }

    func evaluateMute() {
        evaluateJavaScript("if(player && player.mute) player.mute();", completionHandler: nil)
    }

    func evaluateUnMute() {
        evaluateJavaScript("if(player && player.unMute) player.unMute();", completionHandler: nil)
    }

    func evaluateSetVolume(_ volume: Int) {
        evaluateJavaScript(
            "if(player && player.setVolume) player.setVolume(\(volume));",
            completionHandler: nil
        )
    }

    // MARK: - HTML Builder

    private func buildHTML(
        videoId: String,
        autoplay: Bool,
        muted: Bool,
        startSeconds: Int,
        showControls: Bool,
        loop: Bool
    ) -> String {
        let autoplayVal   = autoplay ? 1 : 0
        let muteVal       = muted ? 1 : 0
        let controlsVal   = showControls ? 1 : 0
        let loopVal       = loop ? 1 : 0
        // For loop, YouTube requires playlist = videoId
        let playlistParam = loop ? ", playlist: '\(videoId)'" : ""

        return """
        <!DOCTYPE html>
        <html>
        <head>
          <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
          <style>
            * { margin: 0; padding: 0; box-sizing: border-box; }
            html, body { width: 100%; height: 100%; background: #000; overflow: hidden; }
            #player { width: 100%; height: 100%; }
            iframe { width: 100% !important; height: 100% !important; border: none; }
          </style>
        </head>
        <body>
          <div id="player"></div>
          <script>
            var player;
            var tag = document.createElement('script');
            tag.src = 'https://www.youtube.com/iframe_api';
            tag.onerror = function() {
              window.webkit.messageHandlers.ytError.postMessage({ code: -1 });
            };
            document.head.appendChild(tag);

            function onYouTubeIframeAPIReady() {
              player = new YT.Player('player', {
                width: '100%',
                height: '100%',
                videoId: '\(videoId)',
                playerVars: {
                  autoplay: \(autoplayVal),
                  mute: \(muteVal),
                  controls: \(controlsVal),
                  playsinline: 1,
                  loop: \(loopVal),
                  start: \(startSeconds),
                  rel: 0,
                  modestbranding: 1,
                  enablejsapi: 1\(playlistParam)
                },
                events: {
                  onReady: function(e) {
                    window.webkit.messageHandlers.ytReady.postMessage({});
                  },
                  onStateChange: function(e) {
                    window.webkit.messageHandlers.ytState.postMessage(e.data);
                  },
                  onError: function(e) {
                    window.webkit.messageHandlers.ytError.postMessage(e.data);
                  }
                }
              });
            }
          </script>
        </body>
        </html>
        """
    }
}

// MARK: - WKScriptMessageHandler (weak proxy to avoid retain cycle)

extension YouTubeOverlayView: WKScriptMessageHandler {
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        switch message.name {
        case "ytReady":
            isReady = true
            ytDelegate?.youtubeViewDidBecomeReady(self)
        case "ytState":
            let code = message.body as? Int ?? -1
            ytDelegate?.youtubeView(self, didChangeState: code)
        case "ytError":
            let code: Int
            if let dict = message.body as? [String: Any] {
                code = dict["code"] as? Int ?? -1
            } else {
                code = message.body as? Int ?? -1
            }
            ytDelegate?.youtubeView(self, didReceiveError: code)
        case "ytLog":
            #if DEBUG
            print("[YouTubeOverlay] JS:", message.body)
            #endif
        default:
            break
        }
    }
}

// MARK: - Weak Script Message Proxy (prevents retain cycle between WKWebView and handler)

private class ScriptMessageProxy: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?

    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}
