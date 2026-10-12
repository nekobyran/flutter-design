#ifndef FLUTTER_PLUGIN_FLUTTER_DESIGN_WINDOWS_PLUGIN_H_
#define FLUTTER_PLUGIN_FLUTTER_DESIGN_WINDOWS_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>

#include <memory>

#include "dynamic_island_message_bridge.h"
#include "open_with_bridge.h"
#include "window_chrome_host.h"

namespace flutter_design_windows {

// Owns the reusable Windows surface of flutter_design: the Flutter-painted
// title bar, the DWM material, the window frame hit testing and the two
// application bridges. A stock Flutter runner only has to depend on the
// package; no host runner sources are copied.
class FlutterDesignWindowsPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  explicit FlutterDesignWindowsPlugin(
      flutter::PluginRegistrarWindows* registrar);
  ~FlutterDesignWindowsPlugin() override;

  FlutterDesignWindowsPlugin(const FlutterDesignWindowsPlugin&) = delete;
  FlutterDesignWindowsPlugin& operator=(const FlutterDesignWindowsPlugin&) =
      delete;

 private:
  void HandleChromeCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  flutter::PluginRegistrarWindows* registrar_;
  std::unique_ptr<WindowChromeHost> chrome_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      chrome_channel_;
  int window_proc_delegate_id_ = -1;
  std::unique_ptr<OpenWithBridge> open_with_;
  std::unique_ptr<DynamicIslandMessageBridge> dynamic_island_;
};

}  // namespace flutter_design_windows

#endif  // FLUTTER_PLUGIN_FLUTTER_DESIGN_WINDOWS_PLUGIN_H_
