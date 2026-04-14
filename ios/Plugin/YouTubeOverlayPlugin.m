#import <Foundation/Foundation.h>
#import <Capacitor/Capacitor.h>

CAP_PLUGIN(YoutubeOverlayPlugin, "YoutubeOverlay",
  CAP_PLUGIN_METHOD(show, CAPPluginReturnPromise);
  CAP_PLUGIN_METHOD(updateRect, CAPPluginReturnPromise);
  CAP_PLUGIN_METHOD(hide, CAPPluginReturnPromise);
  CAP_PLUGIN_METHOD(play, CAPPluginReturnPromise);
  CAP_PLUGIN_METHOD(pause, CAPPluginReturnPromise);
  CAP_PLUGIN_METHOD(seekTo, CAPPluginReturnPromise);
  CAP_PLUGIN_METHOD(mute, CAPPluginReturnPromise);
  CAP_PLUGIN_METHOD(unMute, CAPPluginReturnPromise);
  CAP_PLUGIN_METHOD(setVolume, CAPPluginReturnPromise);
)
