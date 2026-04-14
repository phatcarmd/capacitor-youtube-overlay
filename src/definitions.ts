import type { PluginListenerHandle } from '@capacitor/core';

// ─── Main Plugin Interface ────────────────────────────────────────────────────

export interface YoutubeOverlayPlugin {
  /**
   * Show the native YouTube player overlay at the given rect.
   * On iOS: creates a native WKWebView above the Capacitor webview.
   * On Android: no-op (iframe works natively, returns immediately).
   *
   * Call getBoundingClientRect() on your iframe element and pass the result.
   */
  show(options: ShowOptions): Promise<void>;

  /**
   * Update the overlay position and size.
   * Call this on window scroll / resize events to keep the overlay in sync.
   */
  updateRect(options: UpdateRectOptions): Promise<void>;

  /**
   * Hide and destroy the overlay.
   */
  hide(): Promise<void>;

  /**
   * Resume playback (if paused).
   */
  play(): Promise<void>;

  /**
   * Pause playback.
   */
  pause(): Promise<void>;

  /**
   * Seek to a specific time.
   */
  seekTo(options: SeekOptions): Promise<void>;

  /**
   * Mute the player.
   */
  mute(): Promise<void>;

  /**
   * Unmute the player.
   */
  unMute(): Promise<void>;

  /**
   * Set volume (0–100).
   */
  setVolume(options: VolumeOptions): Promise<void>;

  /**
   * Listen to YouTube player state changes.
   * Fired when the player starts/stops/buffers/ends.
   */
  addListener(
    eventName: 'stateChange',
    listenerFunc: (event: PlayerStateEvent) => void,
  ): Promise<PluginListenerHandle>;

  /**
   * Listen to YouTube player errors.
   */
  addListener(
    eventName: 'playerError',
    listenerFunc: (event: PlayerErrorEvent) => void,
  ): Promise<PluginListenerHandle>;

  /**
   * Listen for when the native overlay is ready to receive commands.
   */
  addListener(
    eventName: 'ready',
    listenerFunc: () => void,
  ): Promise<PluginListenerHandle>;

  removeAllListeners(): Promise<void>;
}

// ─── Option Types ─────────────────────────────────────────────────────────────

/**
 * A simplified rect object mirroring DOMRect fields.
 * Pass iframe.getBoundingClientRect() values here.
 */
export interface OverlayRect {
  /** Left edge of the element, relative to the viewport (CSS pixels) */
  x: number;
  /** Top edge of the element, relative to the viewport (CSS pixels) */
  y: number;
  /** Width in CSS pixels */
  width: number;
  /** Height in CSS pixels */
  height: number;
}

export interface ShowOptions {
  /** YouTube video ID (the part after `v=` in the YouTube URL) */
  videoId: string;
  /** Bounding rect of the iframe placeholder element (viewport-relative) */
  rect: OverlayRect;
  /**
   * Current vertical scroll position of the page (window.scrollY).
   * Required to correctly position the overlay when page is scrolled.
   * @default 0
   */
  webViewScrollY?: number;
  /**
   * Current horizontal scroll position (window.scrollX).
   * @default 0
   */
  webViewScrollX?: number;
  /**
   * Start playback automatically.
   * NOTE: iOS requires user gesture for unmuted autoplay.
   * Use mute:true to allow autoplay without gesture.
   * @default false
   */
  autoplay?: boolean;
  /**
   * Start player muted.
   * Combine with autoplay:true to achieve autoplay on iOS without gesture requirement.
   * @default false
   */
  mute?: boolean;
  /**
   * Start time in seconds.
   * @default 0
   */
  startSeconds?: number;
  /**
   * Show YouTube player controls.
   * @default true
   */
  showControls?: boolean;
  /**
   * Loop the video.
   * @default false
   */
  loop?: boolean;
  /**
   * Corner radius of the overlay view in points.
   * @default 0
   */
  cornerRadius?: number;
  /**
   * Background color behind the player while loading (hex string e.g. "#000000").
   * @default "#000000"
   */
  backgroundColor?: string;
}

export interface UpdateRectOptions {
  /** Updated bounding rect of the iframe placeholder */
  rect: OverlayRect;
  /** Current window.scrollY */
  webViewScrollY?: number;
  /** Current window.scrollX */
  webViewScrollX?: number;
  /** Whether to animate the position change */
  animated?: boolean;
}

export interface SeekOptions {
  /** Target time in seconds */
  seconds: number;
  /** Whether to allow seek ahead (preload). @default true */
  allowSeekAhead?: boolean;
}

export interface VolumeOptions {
  /** Volume level 0–100 */
  volume: number;
}

// ─── Event Types ──────────────────────────────────────────────────────────────

export type PlayerState =
  | 'unstarted'  // -1
  | 'ended'      //  0
  | 'playing'    //  1
  | 'paused'     //  2
  | 'buffering'  //  3
  | 'cued';      //  5

export interface PlayerStateEvent {
  state: PlayerState;
  /** Raw YouTube player state code (-1, 0, 1, 2, 3, 5) */
  code: number;
}

export interface PlayerErrorEvent {
  /**
   * YouTube IFrame API error codes:
   * 2  – invalid parameter
   * 5  – HTML5 player error
   * 100– video not found
   * 101– owner disallowed embedding
   * 150– owner disallowed embedding (same as 101)
   */
  code: number;
  message: string;
}
