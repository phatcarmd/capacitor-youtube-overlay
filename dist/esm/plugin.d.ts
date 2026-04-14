import type { YoutubeOverlayPlugin } from './definitions';
/**
 * The YoutubeOverlay plugin instance.
 *
 * iOS: renders a native WKWebView overlay at the specified rect.
 * Android: no-op stub (iframe works fine on Android, resolves immediately).
 * Web: no-op stub.
 */
declare const YoutubeOverlay: YoutubeOverlayPlugin;
export { YoutubeOverlay };
