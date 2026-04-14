import Capacitor
import UIKit

// ─── YouTubeOverlayPlugin ─────────────────────────────────────────────────────
//
// Capacitor plugin entry point. Bridges JS calls to YouTubeOverlayManager.
//
// All UI work is dispatched to the main thread via DispatchQueue.main.async
// because WKWebView and UIView APIs must be called on the main thread.
//
// ─────────────────────────────────────────────────────────────────────────────

@objc(YoutubeOverlayPlugin)
public class YoutubeOverlayPlugin: CAPPlugin {

    private let impl = YouTubeOverlayManager.shared

    // MARK: - Plugin Lifecycle

    public override func load() {
        // Wire up event callbacks from the manager → JS listeners
        Task { @MainActor in
            impl.onStateChange = { [weak self] code in
                guard let self = self else { return }
                let state = self.playerStateName(for: code)
                self.notifyListeners("stateChange", data: [
                    "state": state,
                    "code": code
                ])
            }

            impl.onError = { [weak self] code in
                guard let self = self else { return }
                self.notifyListeners("playerError", data: [
                    "code": code,
                    "message": self.playerErrorMessage(for: code)
                ])
            }

            impl.onReady = { [weak self] in
                self?.notifyListeners("ready", data: [:])
            }
        }
    }

    // MARK: - show

    @objc func show(_ call: CAPPluginCall) {
        guard let videoId = call.getString("videoId"), !videoId.isEmpty else {
            call.reject("videoId is required")
            return
        }

        guard
            let rectDict = call.getObject("rect"),
            let x = rectDict["x"] as? Double,
            let y = rectDict["y"] as? Double,
            let width = rectDict["width"] as? Double,
            let height = rectDict["height"] as? Double
        else {
            call.reject("rect with x, y, width, height is required")
            return
        }

        let rect = CGRect(x: x, y: y, width: width, height: height)
        let scrollY     = call.getDouble("webViewScrollY") ?? 0.0
        let scrollX     = call.getDouble("webViewScrollX") ?? 0.0
        let autoplay    = call.getBool("autoplay")     ?? false
        let muted       = call.getBool("mute")         ?? false
        let start       = call.getInt("startSeconds")  ?? 0
        let controls    = call.getBool("showControls") ?? true
        let loop        = call.getBool("loop")         ?? false
        let radius      = call.getDouble("cornerRadius") ?? 0.0

        guard let webView = self.webView else {
            call.reject("webView not available")
            return
        }

        DispatchQueue.main.async {
            self.impl.show(
                videoId: videoId,
                rect: rect,
                scrollY: CGFloat(scrollY),
                scrollX: CGFloat(scrollX),
                autoplay: autoplay,
                muted: muted,
                startSeconds: start,
                showControls: controls,
                loop: loop,
                cornerRadius: CGFloat(radius),
                webView: webView
            )
            call.resolve()
        }
    }

    // MARK: - updateRect

    @objc func updateRect(_ call: CAPPluginCall) {
        guard
            let rectDict = call.getObject("rect"),
            let x = rectDict["x"] as? Double,
            let y = rectDict["y"] as? Double,
            let width = rectDict["width"] as? Double,
            let height = rectDict["height"] as? Double
        else {
            call.reject("rect with x, y, width, height is required")
            return
        }

        let rect      = CGRect(x: x, y: y, width: width, height: height)
        let scrollY   = call.getDouble("webViewScrollY") ?? 0.0
        let scrollX   = call.getDouble("webViewScrollX") ?? 0.0
        let animated  = call.getBool("animated") ?? false

        guard let webView = self.webView else {
            call.resolve()  // Silently succeed — overlay may not be shown
            return
        }

        DispatchQueue.main.async {
            self.impl.updateRect(
                rect: rect,
                scrollY: CGFloat(scrollY),
                scrollX: CGFloat(scrollX),
                animated: animated,
                webView: webView
            )
            call.resolve()
        }
    }

    // MARK: - hide

    @objc func hide(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.impl.hide()
            call.resolve()
        }
    }

    // MARK: - Player Controls

    @objc func play(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.impl.play()
            call.resolve()
        }
    }

    @objc func pause(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.impl.pause()
            call.resolve()
        }
    }

    @objc func seekTo(_ call: CAPPluginCall) {
        let seconds        = call.getDouble("seconds") ?? 0.0
        let allowSeekAhead = call.getBool("allowSeekAhead") ?? true
        DispatchQueue.main.async {
            self.impl.seekTo(seconds: seconds, allowSeekAhead: allowSeekAhead)
            call.resolve()
        }
    }

    @objc func mute(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.impl.mute()
            call.resolve()
        }
    }

    @objc func unMute(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.impl.unMute()
            call.resolve()
        }
    }

    @objc func setVolume(_ call: CAPPluginCall) {
        let volume = call.getInt("volume") ?? 100
        DispatchQueue.main.async {
            self.impl.setVolume(volume)
            call.resolve()
        }
    }

    // MARK: - Helpers

    private func playerStateName(for code: Int) -> String {
        switch code {
        case -1: return "unstarted"
        case  0: return "ended"
        case  1: return "playing"
        case  2: return "paused"
        case  3: return "buffering"
        case  5: return "cued"
        default: return "unknown"
        }
    }

    private func playerErrorMessage(for code: Int) -> String {
        switch code {
        case   2: return "Invalid parameter value"
        case   5: return "HTML5 player error"
        case 100: return "Video not found"
        case 101: return "Embedding not allowed by video owner"
        case 150: return "Embedding not allowed by video owner"
        case  -1: return "YouTube IFrame API failed to load (network error?)"
        default:  return "Unknown error (code: \(code))"
        }
    }
}
