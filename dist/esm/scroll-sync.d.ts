/**
 * Attach scroll and resize listeners that automatically keep the YouTube
 * overlay in sync with a given iframe/placeholder element.
 *
 * Returns a cleanup function — call it when you hide the overlay or
 * when your component is destroyed.
 *
 * @example
 * ```ts
 * const iframeEl = document.querySelector('#yt-placeholder') as HTMLElement;
 * const stopSync = syncOverlayPosition(iframeEl);
 *
 * // Later, when done:
 * stopSync();
 * await YoutubeOverlay.hide();
 * ```
 */
export declare function syncOverlayPosition(element: HTMLElement, options?: {
    animated?: boolean;
}): () => void;
/**
 * Convenience: shows the YouTube overlay for a given element and immediately
 * starts syncing position on scroll/resize.
 *
 * @returns cleanup function that stops sync (does NOT hide the overlay)
 *
 * @example
 * ```ts
 * // In your Ionic page:
 * const iframe = document.querySelector('#yt-frame') as HTMLElement;
 * const stopSync = await showAndSync(iframe, 'dQw4w9WgXcQ', { autoplay: true, mute: true });
 *
 * // On page leave / component destroy:
 * stopSync();
 * await YoutubeOverlay.hide();
 * ```
 */
export declare function showAndSync(element: HTMLElement, videoId: string, opts?: {
    autoplay?: boolean;
    mute?: boolean;
    startSeconds?: number;
    showControls?: boolean;
    loop?: boolean;
    cornerRadius?: number;
    backgroundColor?: string;
}): Promise<() => void>;
