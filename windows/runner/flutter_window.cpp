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
  backdrop_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          messenger_.get(), windows_shell::kBackdropChannel,
          &flutter::StandardMethodCodec::GetInstance());
  backdrop_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "getState") {
          result->Success(EncodeBackdropState(GetBackdropState()));
          return;
        }
        if (call.method_name() == "setEnabled") {
          const auto* arguments =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (!arguments) {
            result->Error("INVALID_ARGUMENT", "Expected argument map.");
            return;
          }
          const auto it = arguments->find(flutter::EncodableValue("enabled"));
          if (it == arguments->end()) {
            result->Error("INVALID_ARGUMENT", "enabled is required.");
            return;
          }
          const auto* enabled = std::get_if<bool>(&it->second);
          if (!enabled) {
            result->Error("INVALID_ARGUMENT", "enabled must be bool.");
            return;
          }
          result->Success(
              EncodeBackdropState(SetBackdropRequested(*enabled)));
          return;
        }
        if (call.method_name() == "applyToView") {
          const auto* arguments =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (!arguments) {
            result->Error("INVALID_ARGUMENT", "Expected argument map.");
            return;
          }
          const auto it = arguments->find(flutter::EncodableValue("viewId"));
          if (it == arguments->end()) {
            result->Error("INVALID_ARGUMENT", "viewId is required.");
            return;
          }
          int64_t view_id = -1;
          if (const auto* value = std::get_if<int64_t>(&it->second)) {
            view_id = *value;
          } else if (const auto* value32 = std::get_if<int32_t>(&it->second)) {
            view_id = *value32;
          }
          const HWND child = MultiViewDesktopGetFlutterHwnd(view_id);
          const HWND top = child ? GetAncestor(child, GA_ROOT) : nullptr;
          if (!top) {
            result->Error("VIEW_NOT_FOUND", "No native window for view id.");
            return;
          }
          const WindowsBackdropState state =
              WindowsBackdropController::ApplyToWindow(
                  top, GetBackdropState().requested);
          if (state.effective) {
            MARGINS margins{-1, -1, -1, -1};
            DwmExtendFrameIntoClientArea(top, &margins);
          }
          result->Success(EncodeBackdropState(state));
          return;
        }
        result->NotImplemented();
      });

  SetChildContent(flutter_hwnd);
  return true;
}

void FlutterWindow::OnDestroy() {
  backdrop_channel_.reset();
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

flutter::EncodableValue FlutterWindow::EncodeBackdropState(
    const WindowsBackdropState& state) const {
  return flutter::EncodableValue(flutter::EncodableMap{
      {flutter::EncodableValue("requested"),
       flutter::EncodableValue(state.requested)},
      {flutter::EncodableValue("effective"),
       flutter::EncodableValue(state.effective)},
      {flutter::EncodableValue("supported"),
       flutter::EncodableValue(state.supported)},
      {flutter::EncodableValue("reason"),
       flutter::EncodableValue(state.reason)},
  });
}

void FlutterWindow::SendBackdropState(const WindowsBackdropState& state) {
  if (!backdrop_channel_) return;
  backdrop_channel_->InvokeMethod(
      "stateChanged",
      std::make_unique<flutter::EncodableValue>(EncodeBackdropState(state)));
}

void FlutterWindow::OnBackdropStateChanged(
    const WindowsBackdropState& state) {
  SendBackdropState(state);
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
