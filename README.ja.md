# capacitor-youtube-overlay

[English](README.md) | [Français](README.fr.md) | [Tiếng Việt](README.vi.md) | [日本語](README.ja.md)

<p align="left">
  <img src="https://img.shields.io/badge/Capacitor-5.x-blue?style=flat-square" alt="Capacitor 5.x" />
  <img src="https://img.shields.io/badge/Platforms-iOS-28A745?style=flat-square" alt="Platforms: iOS" />
  <img src="https://img.shields.io/badge/License-MIT-E1AD01?style=flat-square" alt="License: MIT" />
</p>

iOS 用の Capacitor プラグインで、WebView iframe の位置にネイティブ WKWebView YouTube プレーヤーをオーバーレイ表示します。YouTube 埋め込み時によく発生する iOS エラー 153（メディア再生不可 / WKWebView でのクロスオリジン制約）を解決します。

Android と Web では、このプラグインは即座にリターン (no-op) するため、標準の `<iframe>` フォールバックが完全に機能します。

## Installation

このプラグインはローカルでビルドされています：

```bash
npm install /path/to/capacitor-youtube-overlay
npx cap sync
```

## How It Works

1. HTML 内にプレースホルダーとして `<iframe>` または `<div>` を作成します。
2. このプレースホルダーの `getBoundingClientRect()` の結果をプラグインに渡します。
3. **iOS での動作**: プラグインは YouTube プレーヤーを含むネイティブな `WKWebView` を作成し、プレースホルダーの上に正確に配置します。スクロールおよびリサイズイベントも同期されます。
4. **Android/Web での動作**: プラグインは何も実行しません。プレースホルダーで通常の YouTube `<iframe>` を使用することができます。

## Usage in Ionic (Angular / React / Vue)

非常に便利なヘルパー関数 `showAndSync` がプラグインですぐ提供されます。

### Example (Angular / Vue / Vanilla JS)

```html
<!-- プレースホルダー（The placeholder）。
     iOS では、ネイティブビューがこれを覆います。
     Android/Web では、この iframe は正常に動作します。 -->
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
  
  // 破棄時に削除できるようにリスナーの参照を保持する
  private stateListener?: PluginListenerHandle;
  private errorListener?: PluginListenerHandle;
  private readyListener?: PluginListenerHandle;

  async ngAfterViewInit() {
    // iOS 上でのみオーバーレイを表示。Android/Web は iframe を直接使用するため問題なし。
    if (Capacitor.getPlatform() === 'ios') {
      
      // 1. プレーヤー表示前にイベントリスナーをセットアップ
      await this.setupYouTubeListeners();
      
      const el = this.iframeRef.nativeElement;
      
      // 2. showAndSync により、スクロール/リサイズのポーリングが自動的にアタッチされ、
      // ネイティブビューが HTML 要素の位置に吸着し続けます。
      this.stopSyncFn = await showAndSync(el, this.videoId, {
        autoplay: true,
        mute: true, // iOS では自動再生時にミュートにすることを推奨
        cornerRadius: 12, // 綺麗な角丸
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
      // 1. スクロール同期のポーリングを停止
      if (this.stopSyncFn) this.stopSyncFn();
      
      // 2. メモリリークを防ぐため、すべてのリスナーを削除
      if (this.stateListener) await this.stateListener.remove();
      if (this.errorListener) await this.errorListener.remove();
      if (this.readyListener) await this.readyListener.remove();
      
      // 3. ネイティブオーバーレイを非表示（破棄）
      await YoutubeOverlay.hide();
    }
  }
  
  // オプション: ネイティブプレーヤーをプログラムで制御できます
  async playVideo() {
    await YoutubeOverlay.play();
  }
}
```

## API

`YoutubeOverlay` に対するすべての呼び出しは `Promise<void>` を返します。非対応プラットフォーム（Android/Web）では、これらのメソッドは即座に解決（resolve）され何も実行されないため、標準の iframe フォールバックが完全に機能します。このプラグインは iOS 上でのみネイティブロジックを実行します。

### `show(options: ShowOptions)`
HTML 要素の上にネイティブ YouTube オーバーレイを初期化して表示します。
- **Parameters (`options`)**: 
  - `videoId` (string): YouTube の動画 ID（URL の `?v=` の後の部分）。
  - `rect` (OverlayRect): `getBoundingClientRect()` を用いてプレースホルダー HTML から取得した `{ x, y, width, height }` の座標。
  - `webViewScrollY` / `webViewScrollX` (number): ウィンドウの現在のスクロール幅。通常は `window.scrollY` を渡します。
  - `autoplay` (boolean): 動画を自動再生するかどうか（注：iOS ではユーザー操作なしでの自動再生には `mute: true` と組み合わせる必要があります）。
  - `mute` (boolean): プレーヤーをミュート（消音）で起動します。
  - `startSeconds` (number): 動画を開始する時間（秒単位）。
  - `showControls` (boolean): YouTube プレーヤーのコントロールバーを表示します（デフォルト：true）。
  - `loop` (boolean): 動画が終了したときにループ再生します（デフォルト：false）。
  - `cornerRadius` (number): ネイティブビューの角丸の半径を指定します（例：12）。
  - `backgroundColor` (string): プレーヤーが読み込み中の際の背景表示（16進数カラー）。 (デフォルト: "#000000").
- **Returns**: `Promise<void>` (ネイティブレクチャー完了時に Resolve しますが、`videoId` や `rect` の欠落時は Reject エラーが返ります)。

---
### `updateRect(options: UpdateRectOptions)`
スクロールやリサイズの際にネイティブビューの位置とサイズを更新します。組み込みの `showAndSync` ヘルパーが自動的に 60fps スピードでこれを呼び出します。
- **Parameters**: `rect` (更新後の座標), `webViewScrollY`, `animated` (座標の遷移にアニメーション適用).
- **Returns**: `Promise<void>`.

---
### `hide()`
メモリを解放するために、ネイティブビューを非表示にし、完全に破壊破棄します。
- 再生中にかかわらず内部のビデオはただちに停止されます。
- **Returns**: `Promise<void>`.

---
### 再生コントロール (Playback Controls): `play()`, `pause()`, `mute()`, `unMute()`
映像の基本再生操作システムです。呼び出す際にはパラメータは不要です。
- **Returns**: `Promise<void>`.

---
### `seekTo(options: { seconds: number; allowSeekAhead?: boolean })`
動画内の指定された時間までシーク（ジャンプ）します。
- **Parameters**: `seconds` (ジャンプする目標の秒数設定).
- **Returns**: `Promise<void>`.

---
### `setVolume(options: { volume: number })`
ビデオプレーヤーの各種音量ボリュームを設定します。
- **Parameters**: `volume` (0 から 100 の範囲の数値).
- **Returns**: `Promise<void>`.

---
### イベントリスナー (Event Listeners)
統合されたネイティブYoutubeプレーヤ本体から発生する各種イベント通信を内部取得します。
**Method**: `addListener(eventName, callback): Promise<PluginListenerHandle>`

1. **Event `stateChange`**: プレーヤー本体のステート（状態）変化時に発生する。`event.state` プロパティの文字列（例：`'unstarted'`, `'ended'`, `'playing'`, `'paused'`, `'buffering'`, `'cued'`）が返ってきます。
2. **Event `playerError`**: 各種エラー（再生制限のかかったリンクなど）に遭遇した時点で反応。`event.code` および詳細テキストの `event.message` が含まれます。
3. **Event `ready`**: Iframe API内部が十分に準備され動作可能となる完了直後の瞬間に発火する機能。

#### `removeAllListeners()`
全ての作成取得リスナーを強制削除します。アプリケーションが破棄されるとき（メモリリーク対策時等）に必ず使用するようにしてください。

## Author

**Phat Vuong** (`phatvuong.sm@gmail.com`)

## License

MIT
