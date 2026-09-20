#include "flutter_window.h"

#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>
#include <multiview_desktop/multi_view_desktop_plugin.h>

#include "flutter/generated_plugin_registrant.h"
#include "windows_shell_contract.h"

#ifndef WM_NCUAHDRAWCAPTION
#define WM_NCUAHDRAWCAPTION 0x00AE
#endif

#ifndef WM_NCUAHDRAWFRAME
#define WM_NCUAHDRAWFRAME 0x00AF
#endif

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() { Destroy(); }

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) return false;

  const RECT frame = GetClientArea();
  const int width = frame.right - frame.left;
  const int height = frame.bottom - frame.top;

  MultiViewDesktopPrepareEngine(project_, GetHandle());
  MultiViewDesktopCreateMainView(GetHandle(), width, height, RegisterPlugins);

  const int64_t main_view_id = MultiViewDesktopGetMainViewId();
  const HWND flutter_hwnd = MultiViewDesktopGetFlutterHwnd(main_view_id);
  const FlutterDesktopEngineRef engine = MultiViewDesktopGetEngineRef();
  if (!engine || !flutter_hwnd) return false;

  messenger_ = std::make_unique<flutter::BinaryMessengerImpl>(
      FlutterDesktopEngineGetMessenger(engine));
  dynamic_island_message_bridge_ =
      std::make_unique<DynamicIslandMessageBridge>(messenger_.get(), GetHandle());
  open_with_bridge_ =
      std::make_unique<OpenWithBridge>(messenger_.get());
  caption_visual_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          messenger_.get(), windows_shell::kCaptionVisualChannel,
          &flutter::StandardMethodCodec::GetInstance());

  SetChildContent(flutter_hwnd);
  return true;
}

void FlutterWindow::OnDestroy() {
  caption_visual_channel_.reset();
  dynamic_island_message_bridge_.reset();
  open_with_bridge_.reset();
  messenger_.reset();
  Win32Window::OnDestroy();
}

void FlutterWindow::OnCaptionButtonVisualState(int hovered_button,
                                               int pressed_button) {
  if (!caption_visual_channel_) return;
  auto state = std::make_unique<flutter::EncodableValue>(
      flutter::EncodableMap{
          {flutter::EncodableValue("viewId"),
           flutter::EncodableValue(
               static_cast<int64_t>(MultiViewDesktopGetMainViewId()))},
          {flutter::EncodableValue("hovered"),
           flutter::EncodableValue(hovered_button)},
          {flutter::EncodableValue("pressed"),
           flutter::EncodableValue(pressed_button)},
          {flutter::EncodableValue("maximized"),
           flutter::EncodableValue(IsZoomed(GetHandle()) != FALSE)},
      });
  caption_visual_channel_->InvokeMethod("update", std::move(state));
}

LRESULT FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                                      WPARAM const wparam,
                                      LPARAM const lparam) noexcept {
  switch (message) {
    case WM_NCCALCSIZE:
    case WM_NCACTIVATE:
    case WM_NCPAINT:
    case WM_NCUAHDRAWCAPTION:
    case WM_NCUAHDRAWFRAME:
    case WM_GETMINMAXINFO:
    case WM_NCHITTEST:
    case WM_NCLBUTTONDOWN:
    case WM_NCLBUTTONUP:
    case WM_NCLBUTTONDBLCLK:
    case WM_NCRBUTTONUP:
    case WM_NCMOUSEMOVE:
    case WM_NCMOUSELEAVE:
    case WM_NCMOUSEHOVER:
      return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
  }

  if (message == WM_FONTCHANGE) {
    FlutterDesktopEngineReloadSystemFonts(MultiViewDesktopGetEngineRef());
  }

  LRESULT result = 0;
  if (MultiViewDesktopHandleWindowProc(
          hwnd, message, wparam, lparam, &result)) {
    return result;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
