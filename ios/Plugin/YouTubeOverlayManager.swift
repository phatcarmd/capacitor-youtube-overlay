import UIKit
import WebKit

// ─── YouTubeOverlayManager ────────────────────────────────────────────────────
//
// Singleton that manages the lifecycle and positioning of the native
// YouTubeOverlayView. The view is added as a sibling of the Capacitor WKWebView
// inside the app's main window, so it renders on top without being clipped by
// the webview's scroll view.
//
// Coordinate system notes:
//   - JS passes rect in CSS pixels, viewport-relative (getBoundingClientRect).
//   - On iOS, 1 CSS pixel = 1 UIKit point (UIKit handles Retina scaling).
//   - We must compensate for the Capacitor webview's origin within the window,
//     and any safe area insets that Capacitor may have applied.
//
// ─────────────────────────────────────────────────────────────────────────────

@MainActor
final class YouTubeOverlayManager {

    // MARK: - Singleton

    static let shared = YouTubeOverlayManager()
    private init() {}

    // MARK: - Properties

    private var overlayView: YouTubeOverlayView?

    /// Callback to forward player events to the plugin
    var onStateChange: ((Int) -> Void)?
    var onError: ((Int) -> Void)?
    var onReady: (() -> Void)?

    // MARK: - Show

    /// Create and display the YouTube overlay.
    ///
    /// - Parameters:
    ///   - videoId: YouTube video ID
    ///   - rect: viewport-relative rect from JS (x, y, width, height in CSS px)
    ///   - scrollY: window.scrollY at the time of the call
    ///   - scrollX: window.scrollX
    ///   - autoplay: autoplay flag
    ///   - muted: muted flag
    ///   - startSeconds: start time
    ///   - showControls: show player controls
    ///   - loop: loop flag
    ///   - cornerRadius: corner radius in points
    ///   - webView: the Capacitor WKWebView (used to find the correct parent)
    func show(
        videoId: String,
        rect: CGRect,
        scrollY: CGFloat,
        scrollX: CGFloat,
        autoplay: Bool,
        muted: Bool,
        startSeconds: Int,
        showControls: Bool,
        loop: Bool,
        cornerRadius: CGFloat,
        webView: WKWebView
    ) {
        // Remove any existing overlay first
        removeOverlay()

        // Resolve the container view and convert the rect
        guard let containerView = resolveContainer(for: webView) else {
            print("[YouTubeOverlayManager] Could not resolve container view")
            return
        }

        let frame = convertRect(
            rect,
            scrollY: scrollY,
            scrollX: scrollX,
            webView: webView,
            in: containerView
        )

        let view = YouTubeOverlayView(frame: frame)
        view.ytDelegate = self
        view.layer.cornerRadius = cornerRadius
        view.layer.masksToBounds = cornerRadius > 0

        containerView.addSubview(view)
        self.overlayView = view

        view.loadVideo(
            videoId: videoId,
            autoplay: autoplay,
            muted: muted,
            startSeconds: startSeconds,
            showControls: showControls,
            loop: loop
        )
    }

    // MARK: - Update Position

    func updateRect(
        rect: CGRect,
        scrollY: CGFloat,
        scrollX: CGFloat,
        animated: Bool,
        webView: WKWebView
    ) {
        guard let overlay = overlayView,
              let containerView = overlay.superview else { return }

        let frame = convertRect(
            rect,
            scrollY: scrollY,
            scrollX: scrollX,
            webView: webView,
            in: containerView
        )

        if animated {
            UIView.animate(withDuration: 0.15) {
                overlay.frame = frame
            }
        } else {
            overlay.frame = frame
        }
    }

    // MARK: - Hide

    func hide() {
        removeOverlay()
    }

    // MARK: - Player Controls

    func play() {
        overlayView?.evaluatePlay()
    }

    func pause() {
        overlayView?.evaluatePause()
    }

    func seekTo(seconds: Double, allowSeekAhead: Bool) {
        overlayView?.evaluateSeek(to: seconds, allowSeekAhead: allowSeekAhead)
    }

    func mute() {
        overlayView?.evaluateMute()
    }

    func unMute() {
        overlayView?.evaluateUnMute()
    }

    func setVolume(_ volume: Int) {
        overlayView?.evaluateSetVolume(volume)
    }

    // MARK: - Private Helpers

    private func removeOverlay() {
        overlayView?.removeFromSuperview()
        overlayView = nil
    }

    /// Resolve the best container view for the overlay.
    ///
    /// Preference order:
    /// 1. webView.superview (so overlay is sibling of webView, rendered above it)
    /// 2. key window root view controller's view
    ///
    /// We intentionally do NOT add as subview of webView itself, because webView
    /// clips its subviews when scrolled.
    private func resolveContainer(for webView: WKWebView) -> UIView? {
        if let superview = webView.superview {
            return superview
        }
        // Fallback: use the root view controller's view
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first
        return scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController?.view
    }

    /// Convert a JS viewport-relative rect to the coordinate system of `containerView`.
    ///
    /// `rect` from JS: origin is top-left of the **viewport** (what the user sees),
    /// not the document. So scrollY does NOT need to be added — the rect is already
    /// in screen space. We just need to offset by the webview's origin within the
    /// container view.
    private func convertRect(
        _ rect: CGRect,
        scrollY: CGFloat,
        scrollX: CGFloat,
        webView: WKWebView,
        in containerView: UIView
    ) -> CGRect {
        // Origin of webView within containerView
        let webViewOriginInContainer = webView.convert(CGPoint.zero, to: containerView)

        // The JS rect is viewport-relative, meaning:
        // rect.origin.y = 0 means "top of what user sees" = webView.frame.origin.y
        // (after accounting for safe area / navigation bar that Capacitor respects).
        //
        // We need to find where the webView's visible top is in the container's coordinate space.
        // webViewOriginInContainer.y gives us the webView top edge in container coords.
        //
        // IMPORTANT: Capacitor renders the webView with its frame starting at y=0 in many
        // setups, but we still use convert() to be safe with nav bars / tab bars.

        // getBoundingClientRect() is already viewport relative, so it inherently includes scroll offsets.
        // We MUST NOT subtract scrollX or scrollY here, otherwise we double-subtract!
        let x = webViewOriginInContainer.x + rect.origin.x
        let y = webViewOriginInContainer.y + rect.origin.y

        return CGRect(x: x, y: y, width: rect.width, height: rect.height)
    }
}

// MARK: - YouTubeOverlayViewDelegate

extension YouTubeOverlayManager: YouTubeOverlayViewDelegate {
    nonisolated func youtubeView(_ view: YouTubeOverlayView, didChangeState code: Int) {
        Task { @MainActor in
            self.onStateChange?(code)
        }
    }

    nonisolated func youtubeView(_ view: YouTubeOverlayView, didReceiveError code: Int) {
        Task { @MainActor in
            self.onError?(code)
        }
    }

    nonisolated func youtubeViewDidBecomeReady(_ view: YouTubeOverlayView) {
        Task { @MainActor in
            self.onReady?()
        }
    }
}
