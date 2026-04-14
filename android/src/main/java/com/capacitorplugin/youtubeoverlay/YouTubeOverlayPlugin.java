package com.capacitorplugin.youtubeoverlay;

import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

/**
 * YoutubeOverlayPlugin — Android stub.
 *
 * Android does not suffer from iOS Error 153 with YouTube iframes —
 * the standard <iframe> approach works fine in Android WebView.
 *
 * All methods resolve immediately so the JS layer has a consistent
 * cross-platform API without needing platform guards.
 *
 * If you want to add a proper Android native embed in the future,
 * use the YouTube Android Player API or a custom WebView here.
 */
@CapacitorPlugin(name = "YoutubeOverlay")
public class YouTubeOverlayPlugin extends Plugin {

    @PluginMethod
    public void show(PluginCall call) {
        // No-op on Android: iframe YouTube works natively
        call.resolve();
    }

    @PluginMethod
    public void updateRect(PluginCall call) {
        call.resolve();
    }

    @PluginMethod
    public void hide(PluginCall call) {
        call.resolve();
    }

    @PluginMethod
    public void play(PluginCall call) {
        call.resolve();
    }

    @PluginMethod
    public void pause(PluginCall call) {
        call.resolve();
    }

    @PluginMethod
    public void seekTo(PluginCall call) {
        call.resolve();
    }

    @PluginMethod
    public void mute(PluginCall call) {
        call.resolve();
    }

    @PluginMethod
    public void unMute(PluginCall call) {
        call.resolve();
    }

    @PluginMethod
    public void setVolume(PluginCall call) {
        call.resolve();
    }
}
