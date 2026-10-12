#ifndef RUNNER_DYNAMIC_ISLAND_MESSAGE_BRIDGE_H_
#define RUNNER_DYNAMIC_ISLAND_MESSAGE_BRIDGE_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>

class DynamicIslandOverlayWindow;

// Method-channel bridge for the application-owned WinIsland-style message
// surface that remains visible above other applications without stealing focus.
class DynamicIslandMessageBridge {
 public:
  DynamicIslandMessageBridge(flutter::BinaryMessenger* messenger,
                             HWND main_window);
  ~DynamicIslandMessageBridge();

 private:
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  std::unique_ptr<DynamicIslandOverlayWindow> overlay_;
};

#endif  // RUNNER_DYNAMIC_ISLAND_MESSAGE_BRIDGE_H_
