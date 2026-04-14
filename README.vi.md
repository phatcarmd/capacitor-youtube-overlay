# capacitor-youtube-overlay

[English](README.md) | [Français](README.fr.md) | [Tiếng Việt](README.vi.md) | [日本語](README.ja.md)

<p align="left">
  <img src="https://img.shields.io/badge/Capacitor-5.x-blue?style=flat-square" alt="Capacitor 5.x" />
  <img src="https://img.shields.io/badge/Platforms-iOS-28A745?style=flat-square" alt="Platforms: iOS" />
  <img src="https://img.shields.io/badge/License-MIT-E1AD01?style=flat-square" alt="License: MIT" />
</p>

Capacitor plugin dành cho iOS giúp tạo một native WKWebView YouTube player nằm đè chính xác lên vị trí của khung webview iframe. Giải quyết triệt để lỗi iOS Error 153 (Cấm tự động phát Media / Lỗi cross-origin trong WKWebView) cực kì khó chịu khi nhúng YouTube.

Trên Android và Web, plugin này chỉ đơn giản là trả về ngay lập tức (no-op), cho phép thẻ cấu trúc `<iframe>` mặc định của bạn hoạt động hoàn hảo mà không bị can thiệp.

## Installation

Do plugin này được build ở thiết bị local:

```bash
npm install /path/to/capacitor-youtube-overlay
npx cap sync
```

## How It Works

1. Bạn tạo một thẻ `<iframe>` hoặc `<div>` trong HTML để làm khung giữ chỗ (placeholder).
2. Lấy toạ độ vị trí của thẻ bằng `getBoundingClientRect()` truyền vào plugin.
3. **Trên iOS**: Plugin tạo một thẻ `WKWebView` native chứa YouTube player và ốp nó đè vừa khít lên vị trí HTML của bạn. Tất cả sự kiện scroll và resize đều được tự động đồng bộ hoá.
4. **Trên Android/Web**: Plugin không chạy thao tác gì. Bạn cứ sử dụng thẻ nhúng YouTube `<iframe>` như HTML bình thường.

## Usage in Ionic (Angular / React / Vue)

Plugin có cung cấp sẵn một hàm helper tiện lợi tên là `showAndSync`.

### Example (Angular / Vue / Vanilla JS)

```html
<!-- Khung giữ chỗ (The placeholder). 
     Trên iOS, native view sẽ che lấp khung này.
     Trên Android/Web, iframe này tự động hoạt động như bình thường. -->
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
  
  // Lưu trữ biến tham chiếu listener để xoá khi bị destroy
  private stateListener?: PluginListenerHandle;
  private errorListener?: PluginListenerHandle;
  private readyListener?: PluginListenerHandle;

  async ngAfterViewInit() {
    // Chỉ tạo overlay native trên iOS. Android và Web chạy iframe bình thường.
    if (Capacitor.getPlatform() === 'ios') {
      
      // 1. Setup event listeners TRƯỚC KHI show
      await this.setupYouTubeListeners();
      
      const el = this.iframeRef.nativeElement;
      
      // 2. showAndSync kích hoạt cơ chế polling cuộn/resize tự động
      // giúp native view dính sát vào toạ độ HTML.
      this.stopSyncFn = await showAndSync(el, this.videoId, {
        autoplay: true,
        mute: true, // Khuyên dùng trên iOS chung với autoplay=true
        cornerRadius: 12, // Góc bo tròn xịn xò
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
      // 1. Dừng đồng bộ scroll
      if (this.stopSyncFn) this.stopSyncFn();
      
      // 2. Xóa các listener để chống tràn RAM (memory leak)
      if (this.stateListener) await this.stateListener.remove();
      if (this.errorListener) await this.errorListener.remove();
      if (this.readyListener) await this.readyListener.remove();
      
      // 3. Ẩn và xoá hoàn toàn native overlay
      await YoutubeOverlay.hide();
    }
  }
  
  // Tuỳ chọn: Điều khiển player qua native code
  async playVideo() {
    await YoutubeOverlay.play();
  }
}
```

## API

Tất cả lệnh gọi vào đối tượng `YoutubeOverlay` trả về `Promise<void>` (dùng chung với `await`). Ở trên các nền tảng chưa được hỗ trợ (như Android/Web), các hàm API này sẽ ngay lập tức resolve và không chạy code gì thêm, giúp cấu trúc fallback thẻ iframe cơ bản hoạt động tuyệt vời nhất. Plugin sẽ chỉ kích hoạt logic thuần Native trên hệ điều hành iOS.

### `show(options: ShowOptions)`
Khởi tạo và hiển thị Native YouTube Overlay đè lên phía bề mặt trên thanh HTML.
- **Parameters (`options`)**: 
  - `videoId` (string): Thuộc tính ID video YouTube (phần ký tự sau `?v=`).
  - `rect` (OverlayRect): Object toạ độ khung hình `{ x, y, width, height }` được lấy từ ô HTML giữ chỗ bằng hàm `getBoundingClientRect()`.
  - `webViewScrollY` / `webViewScrollX` (number): Mức độ dịch chuyển thanh cuộn hiện tại của khung cửa số window. Thường truyền vào tham số `window.scrollY`.
  - `autoplay` (boolean): Cố gắng kích hoạt phát video tự động. (Ghi chú: hệ điều hành iOS cực kì khắt khe nên cần kèm thêm lựa chọn `mute: true` để cho phép autoplay mà không cần chạm).
  - `mute` (boolean): Khởi đầu video ở trạng thái tắt tiếng.
  - `startSeconds` (number): Bắt đầu phát video (ví dụ nhảy qua khoảng Giây quy định).
  - `showControls` (boolean): Bật hay hiện thanh công cụ dưới video YouTube. (Mặc định: true).
  - `loop` (boolean): Lặp lại video khi đã chiếu xong. (Mặc định: false).
  - `cornerRadius` (number): Bo góc vòng tròn đối với UI góc giao diện Native. (Ví dụ: 12).
  - `backgroundColor` (string): Hiển thị màu nền tuỳ chọn dạng hex trong thời gian player chuẩn bị loading code. (Mặc định: "#000000").
- **Returns**: `Promise<void>` (Resolve ngay sau khi Native View load đủ dữ liệu kết xuất ảnh, nhưng sẽ Reject ném ra ngoại lệ nếu cung cấp còn thiếu ví dụ như `videoId` hoặc truyền `rect` bị rỗng).

---
### `updateRect(options: UpdateRectOptions)`
Yêu cầu hệ điều hành thiết bị cập nhật lập tức tọa độ hiện tại trên Native view cùng các tác động scroll hoặc resize thay đổi sự kiện. Bộ khung `showAndSync` chạy ngầm đã tính toán kích hoạt tính năng chạy cái này tại mức thiết lập 60 khung trên giây.
- **Parameters**: `rect` (định hình các kích thước), `webViewScrollY`, `animated` (dùng để diễn họa các hiệu ứng di chuyển trang chuyển tiếp có).
- **Returns**: `Promise<void>`.

---
### `hide()`
Quét sạch sẽ giải phóng mọi cache/RAM khi xóa trực tiếp UI Native View khỏi bộ nhớ ảo và xóa khỏi hệ thống.
- Bất kì phiên bản phát nội dung đa chiều truyền thanh hiện hành nào đều lập tức dừng hoàn toàn.
- **Returns**: `Promise<void>`.

---
### Phím Điều khiển (Playback Controls): `play()`, `pause()`, `mute()`, `unMute()`
Hàng loạt phím bấm điều hành căn bản chuẩn YouTube. Function hàm phát gọi vào không dính bất kỳ Input biến parameters rườm rà.
- **Returns**: `Promise<void>`.

---
### `seekTo(options: { seconds: number; allowSeekAhead?: boolean })`
Tiến hoặc lùi video tại bất kỳ mốc đếm lượng điểm chỉ định nhanh chóng (Time seek).
- **Parameters**: `seconds` (Mốc cần di dời trục thời gian cho hợp lí).
- **Returns**: `Promise<void>`.

---
### `setVolume(options: { volume: number })`
Hiệu chỉnh cường độ âm thanh cho trình đa phương tiện.
- **Parameters**: `volume` (Một mác số từ 0 - 100 max maximum).
- **Returns**: `Promise<void>`.

---
### Lắng nghe các Sự Kiện (Event Listeners)
Plugin cung ứng các lệnh gắn sẵn vào Listener giúp nhận biết các chuyển động nhỏ nhất trong native Youtube iframe app báo về.
**Method**: `addListener(eventName, callback): Promise<PluginListenerHandle>`

1. **Event `stateChange`**: Kích ngòi khi đoạn player dời trạng thái nội tại video play-state. Trả tín hiệu về lại chuỗi string `event.state` có thể mang danh: `'unstarted'`, `'ended'`, `'playing'`, `'paused'`, `'buffering'`, `'cued'`.
2. **Event `playerError`**: Kích phát lúc trình duyệt khung Youtube xảy ra lỗi không đáng có (ví dụ khi có lệnh thắt chặt chính sách hạn chế của chủ Youtube). Trả hồi mã `event.code` với đoạn giải mã message thông báo cụ thể `event.message`.
3. **Event `ready`**: Tín hiệu kích động tốt khoảnh khắc hệ thống iframe API tải dữ liệu triệt để từ native thành ra trạng thái nhận chỉ thị vận tải dữ liệu command.

#### `removeAllListeners()`
Loại trừ huỷ sạch các listeners lúc trước lỡ thu gôm trước đó. Khuyên bắt buộc chạy khi hàm tiêu hủy component để cản sự rò rỉ bộ nhớ xảy ra với IOS WebView.

## Author

**Phat Vuong** (`phatvuong.sm@gmail.com`)

## License

MIT
