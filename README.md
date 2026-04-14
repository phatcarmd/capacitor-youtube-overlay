# capacitor-youtube-overlay

[English](README.md) | [Français](README.fr.md) | [Tiếng Việt](README.vi.md) | [日本語](README.ja.md)

<p align="left">
  <img src="https://img.shields.io/badge/Capacitor-5.x-blue?style=flat-square" alt="Capacitor 5.x" />
  <img src="https://img.shields.io/badge/Platforms-iOS-28A745?style=flat-square" alt="Platforms: iOS" />
  <img src="https://img.shields.io/badge/License-MIT-E1AD01?style=flat-square" alt="License: MIT" />
</p>

Capacitor plugin for iOS that renders a native WKWebView YouTube player overlaid on a webview iframe position. Solves the dreaded iOS Error 153 (Media playback not allowed / cross-origin restriction in WKWebView) when embedding YouTube.

On Android and Web, this plugin simply returns immediately (no-op), allowing your standard `<iframe>` fallback to work perfectly.

## Installation

Since this plugin is built locally:

```bash
npm install /path/to/capacitor-youtube-overlay
npx cap sync
```

## How It Works

1. You create an `<iframe>` or `<div>` in your HTML to act as a placeholder.
2. You pass the `getBoundingClientRect()` of this placeholder to the plugin.
3. **On iOS**: The plugin creates a native `WKWebView` with the YouTube player and places it exactly over your placeholder. Scroll and resize events are synced.
4. **On Android/Web**: The plugin does nothing. You just use your normal YouTube `<iframe>` in the placeholder.

## Usage in Ionic (Angular / React / Vue)

We provide a handy helper function `showAndSync` out of the box.

### Example (Angular / Vue / Vanilla JS)

```html
<!-- The placeholder. 
     On iOS, the native view will cover this.
     On Android/Web, this iframe will function normally. -->
<iframe 
  #youtubeIframe
  id="yt-placeholder"
  width="100%" 
  height="300" 
  src="https://www.youtube.com/embed/dQw4w9WgXcQ?autoplay=1&mute=1&playsinline=1" 
  frameborder="0" 
  allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" 
  allowfullscreen>
</iframe>
```

```typescript
import { Component, AfterViewInit, OnDestroy, ElementRef, ViewChild } from '@angular/core';
import { Capacitor, PluginListenerHandle } from '@capacitor/core';
import { 
  showAndSync, 
  YoutubeOverlay, 
  PlayerStateEvent, 
  PlayerErrorEvent 
} from 'capacitor-youtube-overlay';

@Component({
  selector: 'app-youtube',
  templateUrl: './youtube.component.html'
})
export class YoutubeComponent implements AfterViewInit, OnDestroy {
  @ViewChild('youtubeIframe') iframeRef!: ElementRef<HTMLElement>;
  
  private stopSyncFn?: () => void;
  public videoId = 'dQw4w9WgXcQ';
  
  // Keep references to listeners so they can be removed on destroy
  private stateListener?: PluginListenerHandle;
  private errorListener?: PluginListenerHandle;
  private readyListener?: PluginListenerHandle;

  async ngAfterViewInit() {
    // Only overlay on iOS. Android and Web work fine with the iframe directly.
    if (Capacitor.getPlatform() === 'ios') {
      
      // 1. Setup event listeners before showing
      await this.setupYouTubeListeners();
      
      const el = this.iframeRef.nativeElement;
      
      // 2. showAndSync automatically attaches scroll/resize polling
      // so the native view stays attached to your HTML element.
      this.stopSyncFn = await showAndSync(el, this.videoId, {
        autoplay: true,
        mute: true, // Recommended on iOS if autoplay is true
        cornerRadius: 12, // Nice rounded corners
      });
    }
  }

  private async setupYouTubeListeners() {
    this.stateListener = await YoutubeOverlay.addListener('stateChange', (event: PlayerStateEvent) => {
      console.log('Player state changed to:', event.state, 'Code:', event.code);
    });

    this.errorListener = await YoutubeOverlay.addListener('playerError', (event: PlayerErrorEvent) => {
      console.error('YouTube Error:', event.code, event.message);
    });

    this.readyListener = await YoutubeOverlay.addListener('ready', () => {
      console.log('Native YouTube Player is Ready!');
    });
  }

  async ngOnDestroy() {
    if (Capacitor.getPlatform() === 'ios') {
      // 1. Stop the scroll sync polling
      if (this.stopSyncFn) this.stopSyncFn();
      
      // 2. Remove all listeners to prevent memory leaks
      if (this.stateListener) await this.stateListener.remove();
      if (this.errorListener) await this.errorListener.remove();
      if (this.readyListener) await this.readyListener.remove();
      
      // 3. Hide and destroy native overlay
      await YoutubeOverlay.hide();
    }
  }
  
  // Optional: You can control the native player programmatically
  async playVideo() {
    await YoutubeOverlay.play();
  }
}
```

## API

All calls to `YoutubeOverlay` return `Promise<void>`. On platforms that are not supported (Android/Web), these methods will resolve immediately and do nothing, allowing your standard iframe fallback to work flawlessly. The plugin only executes logic natively on iOS.

### `show(options: ShowOptions)`
Initializes and displays the native YouTube Overlay over your HTML element.
- **Parameters (`options`)**: 
  - `videoId` (string): The YouTube video ID (the part after `?v=`).
  - `rect` (OverlayRect): Coordinates `{ x, y, width, height }` taken from your HTML placeholder using `getBoundingClientRect()`.
  - `webViewScrollY` / `webViewScrollX` (number): Current scroll offsets of the window. Usually `window.scrollY`.
  - `autoplay` (boolean): Attempt to automatically play the video. (Note: iOS requires this to be paired with `mute: true` for autoplay without user interaction).
  - `mute` (boolean): Start the player muted.
  - `startSeconds` (number): The time (in seconds) to start the video.
  - `showControls` (boolean): Show the YouTube player controls. (Default: true).
  - `loop` (boolean): Loop the video when it ends. (Default: false).
  - `cornerRadius` (number): The corner radius of the Native View. (e.g., 12).
  - `backgroundColor` (string): The hex background color while the YouTube player is loading. (Default: "#000000").
- **Returns**: `Promise<void>` (Resolves when the Native View completes rendering, Rejects if missing required inputs like `videoId` or `rect`).

---
### `updateRect(options: UpdateRectOptions)`
Updates the position and size of the Native View during scroll or resize events. The built-in `showAndSync` helper calls this automatically at 60fps.
- **Parameters**: `rect` (the updated coordinates), `webViewScrollY`, `animated` (whether to animate the transition).
- **Returns**: `Promise<void>`.

---
### `hide()`
Hides and completely destroys the Native View to free up memory.
- Any actively playing video will be stopped immediately.
- **Returns**: `Promise<void>`.

---
### Playback Controls: `play()`, `pause()`, `mute()`, `unMute()`
Basic playback controls. Called without any parameters.
- **Returns**: `Promise<void>`.

---
### `seekTo(options: { seconds: number; allowSeekAhead?: boolean })`
Seeks to a specified time in the video.
- **Parameters**: `seconds` (The time to seek to).
- **Returns**: `Promise<void>`.

---
### `setVolume(options: { volume: number })`
Sets the video player volume.
- **Parameters**: `volume` (A value from 0 to 100).
- **Returns**: `Promise<void>`.

---
### Event Listeners
Listen to events emitted from the native YouTube player.
**Method**: `addListener(eventName, callback): Promise<PluginListenerHandle>`

1. **Event `stateChange`**: Triggered when the video player state changes. Returns `event.state` which can be: `'unstarted'`, `'ended'`, `'playing'`, `'paused'`, `'buffering'`, `'cued'`.
2. **Event `playerError`**: Triggered when the YouTube player encounters an error (e.g. copyright restricted playback). Returns `event.code` and `event.message`.
3. **Event `ready`**: Triggered when the iframe API is completely loaded and the native view is ready to accept commands.

#### `removeAllListeners()`
Removes all registered listeners. You should definitely call this in your component's destruction lifecycle hook to prevent memory leaks.

## Author

**Phat Vuong** (`phatvuong.sm@gmail.com`)

## License

MIT
