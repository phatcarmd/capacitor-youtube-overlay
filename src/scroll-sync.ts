import type { UpdateRectOptions } from './definitions';
import { YoutubeOverlay } from './plugin';

// ─── Scroll / Resize Sync Utilities ──────────────────────────────────────────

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
export function syncOverlayPosition(
  element: HTMLElement,
  options?: { animated?: boolean },
): () => void {
  let rafPending = false;

  const sync = (): void => {
    if (rafPending) return;
    rafPending = true;
    requestAnimationFrame(() => {
      rafPending = false;
      const rect = element.getBoundingClientRect();
      const updateOpts: UpdateRectOptions = {
        rect: {
          x: rect.x,
          y: rect.y,
          width: rect.width,
          height: rect.height,
        },
        webViewScrollY: window.scrollY,
        webViewScrollX: window.scrollX,
        animated: options?.animated ?? false,
      };
      YoutubeOverlay.updateRect(updateOpts).catch(() => {
        // Overlay may not be shown yet; ignore silently.
      });
    });
  };

  window.addEventListener('scroll', sync, { passive: true });
  window.addEventListener('resize', sync, { passive: true });

  // ResizeObserver observes size, but DOES NOT observe CSS transform/position changes 
  // (e.g. Ionic page transitions). We need a polling mechanism to ensure perfect sync.
  let isPolling = true;
  let lastX = -1;
  let lastY = -1;
  
  const pollPosition = () => {
    if (!isPolling) return;
    const currentRect = element.getBoundingClientRect();
    if (currentRect.x !== lastX || currentRect.y !== lastY) {
      lastX = currentRect.x;
      lastY = currentRect.y;
      sync();
    }
    requestAnimationFrame(pollPosition);
  };
  
  // Start polling
  requestAnimationFrame(pollPosition);

  return () => {
    isPolling = false;
    window.removeEventListener('scroll', sync);
    window.removeEventListener('resize', sync);
  };
}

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
export async function showAndSync(
  element: HTMLElement,
  videoId: string,
  opts?: {
    autoplay?: boolean;
    mute?: boolean;
    startSeconds?: number;
    showControls?: boolean;
    loop?: boolean;
    cornerRadius?: number;
    backgroundColor?: string;
  },
): Promise<() => void> {
  const rect = element.getBoundingClientRect();

  await YoutubeOverlay.show({
    videoId,
    rect: {
      x: rect.x,
      y: rect.y,
      width: rect.width,
      height: rect.height,
    },
    webViewScrollY: window.scrollY,
    webViewScrollX: window.scrollX,
    ...opts,
  });

  return syncOverlayPosition(element);
}
