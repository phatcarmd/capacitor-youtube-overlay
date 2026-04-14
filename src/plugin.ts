import { registerPlugin } from '@capacitor/core';

import type { YoutubeOverlayPlugin } from './definitions';

/**
 * The YoutubeOverlay plugin instance.
 *
 * iOS: renders a native WKWebView overlay at the specified rect.
 * Android: no-op stub (iframe works fine on Android, resolves immediately).
 * Web: no-op stub.
 */
const YoutubeOverlay = registerPlugin<YoutubeOverlayPlugin>('YoutubeOverlay', {
  // No web/Android implementation — native iOS only meaningful target.
  // Android stub is handled in Java (all methods resolve immediately).
});

export { YoutubeOverlay };
