#ifndef FLUTTER_DESIGN_WINDOWS_WINDOW_CHROME_HOST_H_
#define FLUTTER_DESIGN_WINDOWS_WINDOW_CHROME_HOST_H_

#include <dwmapi.h>
#include <windows.h>

#include <memory>

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>

namespace flutter_design_windows {

// Adopts the host top-level window and owns everything the Flutter-painted
// Windows title bar needs: the non-client hit testing, the caption button
// contract, the DWM frame and material, and the two native channels.
class WindowChromeHost {
 public:
  explicit WindowChromeHost(flutter::BinaryMessenger* messenger);
  ~WindowChromeHost();

  WindowChromeHost(const WindowChromeHost&) = delete;
  WindowChromeHost& operator=(const WindowChromeHost&) = delete;

  // Installs the window subclasses. Safe to call repeatedly.
  void AttachTo(HWND top_level);
  void AttachChild(HWND child_view);
  void Detach();

  bool attached() const { return top_level_ != nullptr; }

 private:
  static LRESULT CALLBACK TopLevelSubclassProc(HWND hwnd, UINT message,
                                               WPARAM wparam, LPARAM lparam,
                                               UINT_PTR subclass_id,
                                               DWORD_PTR ref_data);
  static LRESULT CALLBACK ChildSubclassProc(HWND hwnd, UINT message,
                                            WPARAM wparam, LPARAM lparam,
                                            UINT_PTR subclass_id,
                                            DWORD_PTR ref_data);

  LRESULT HandleTopLevelMessage(HWND hwnd, UINT message, WPARAM wparam,
                                LPARAM lparam);
  LRESULT HandleChildMessage(HWND hwnd, UINT message, WPARAM wparam,
                             LPARAM lparam);

  HWND ResolveTopLevel();
  void ApplyChrome();
  void UpdateTheme(bool dark);
  void UpdateCaptionButtons(int hovered, int pressed, bool force = false);
  bool ReapplyBackdrop();
  bool IsBackdropSupported();
  bool SetBackdropEnabled(bool enabled, bool dark);
  void NotifyBackdropActive(bool active);

  flutter::MethodChannel<flutter::EncodableValue> caption_channel_;
  flutter::MethodChannel<flutter::EncodableValue> backdrop_channel_;

  HWND top_level_ = nullptr;
  HWND child_view_ = nullptr;
  bool frame_extension_configured_ = false;
  bool backdrop_requested_ = false;
  bool backdrop_active_ = false;
  bool backdrop_configured_ = false;
  bool material_dark_ = true;
  bool maximized_configured_ = false;
  bool maximized_ = false;
  int hovered_button_ = 0;
  int pressed_button_ = 0;
};

}  // namespace flutter_design_windows

#endif  // FLUTTER_DESIGN_WINDOWS_WINDOW_CHROME_HOST_H_
