#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/binary_messenger_impl.h>
#include <flutter/dart_project.h>
#include <flutter/method_channel.h>

#include <map>
#include <memory>

#include "dynamic_island_message_bridge.h"
#include "secondary_window_chrome.h"
#include "open_with_bridge.h"
#include "win32_window.h"

class FlutterWindow : public Win32Window {
 public:
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  bool OnCreate() override;
  void OnDestroy() override;
  void OnCaptionButtonVisualState(int hovered_button,
                                  int pressed_button) override;
  void OnBackdropStateChanged(const WindowsBackdropState& state) override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  flutter::DartProject project_;
  std::unique_ptr<flutter::BinaryMessengerImpl> messenger_;
  std::unique_ptr<DynamicIslandMessageBridge> dynamic_island_message_bridge_;
  std::unique_ptr<OpenWithBridge> open_with_bridge_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      caption_visual_channel_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      backdrop_channel_;
  std::map<int64_t, std::unique_ptr<SecondaryWindowChrome>>
      secondary_window_chrome_;

  flutter::EncodableValue EncodeBackdropState(
      const WindowsBackdropState& state) const;
  void SendBackdropState(const WindowsBackdropState& state);
  void SendViewBackdropState(int64_t view_id,
                             const WindowsBackdropState& state);
  void SendCaptionVisualState(int64_t view_id, int hovered_button,
                              int pressed_button, bool maximized,
                              bool closable);
  bool EnsureSecondaryWindowChrome(int64_t view_id, HWND window,
                                   HWND flutter_child, bool closable);
  WindowsBackdropState ApplySecondaryWindowState(int64_t view_id,
                                                  HWND window);
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
