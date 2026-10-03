#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"
#include "windows_shell_contract.h"

#ifndef WM_NCUAHDRAWCAPTION
#define WM_NCUAHDRAWCAPTION 0x00AE
#endif

#ifndef WM_NCUAHDRAWFRAME
#define WM_NCUAHDRAWFRAME 0x00AF
#endif

namespace {
constexpr UINT_PTR kShowWindowFallbackTimer = 0x4F57;
constexpr UINT kShowWindowFallbackDelayMs = 350;

// Returns the active desktop wallpaper file path, or an empty string when the
// desktop does not expose one (solid colour backgrounds, managed desktops).
std::string DesktopWallpaperPath() {
  wchar_t path[MAX_PATH * 4] = {};
  if (!SystemParametersInfoW(SPI_GETDESKWALLPAPER, std::size(path), path, 0)) {
    return {};
  }
  const int utf8_length = ::WideCharToMultiByte(
      CP_UTF8, 0, path, -1, nullptr, 0, nullptr, nullptr);
  if (utf8_length <= 1) return {};
  std::string utf8(static_cast<size_t>(utf8_length - 1), '\0');
  ::WideCharToMultiByte(CP_UTF8, 0, path, -1, utf8.data(), utf8_length - 1,
                        nullptr, nullptr);
  return utf8;
}
}

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}


FlutterWindow::~FlutterWindow() { Destroy(); }

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) return false;

  RECT frame = GetClientArea();
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }

      RegisterPlugins(flutter_controller_->engine());
  dynamic_island_message_bridge_ =
      std::make_unique<DynamicIslandMessageBridge>(
          flutter_controller_->engine()->messenger(), GetHandle());

  open_with_bridge_ = std::make_unique<OpenWithBridge>(
      flutter_controller_->engine()->messenger());
    caption_visual_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          windows_shell::kCaptionVisualChannel,
          &flutter::StandardMethodCodec::GetInstance());
  backdrop_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          windows_shell::kBackdropChannel,
          &flutter::StandardMethodCodec::GetInstance());
  backdrop_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "isSupported") {
          result->Success(flutter::EncodableValue(IsSystemBackdropSupported()));
          return;
        }
        if (call.method_name() == "wallpaperPath") {
          const std::string wallpaper = DesktopWallpaperPath();
          result->Success(flutter::EncodableValue(wallpaper));
          return;
        }
        if (call.method_name() == "setEnabled") {
          const auto* arguments =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (!arguments) {
            result->Error("INVALID_ARGUMENT", "arguments must be a map");
            return;
          }
          const auto enabled_it =
              arguments->find(flutter::EncodableValue("enabled"));
          if (enabled_it == arguments->end()) {
            result->Error("INVALID_ARGUMENT", "enabled is required");
            return;
          }
          const auto* enabled = std::get_if<bool>(&enabled_it->second);
          if (!enabled) {
            result->Error("INVALID_ARGUMENT", "enabled must be a boolean");
            return;
          }
          // The application's brightness, not the system's. The tint and the
          // caption glyph theme are derived from it, so a light app on a dark
          // desktop does not get a dark material tint over light content.
          const auto dark_it = arguments->find(flutter::EncodableValue("dark"));
          if (dark_it == arguments->end()) {
            result->Error("INVALID_ARGUMENT", "dark is required");
            return;
          }
          const auto* dark = std::get_if<bool>(&dark_it->second);
          if (!dark) {
            result->Error("INVALID_ARGUMENT", "dark must be a boolean");
            return;
          }
          result->Success(flutter::EncodableValue(
              SetSystemBackdropEnabled(*enabled, *dark)));
          return;
        }
        result->NotImplemented();
      });

  SetChildContent(flutter_controller_->view()->GetNativeWindow());

    flutter_controller_->engine()->SetNextFrameCallback([this]() {
    KillTimer(GetHandle(), kShowWindowFallbackTimer);
    Show();
  });
  SetTimer(GetHandle(), kShowWindowFallbackTimer, kShowWindowFallbackDelayMs,
           nullptr);
  flutter_controller_->ForceRedraw();
  Show();
  return true;
}



void FlutterWindow::OnDestroy() {
  backdrop_channel_ = nullptr;
  caption_visual_channel_ = nullptr;

  dynamic_island_message_bridge_ = nullptr;

  open_with_bridge_ = nullptr;
  flutter_controller_ = nullptr;
  Win32Window::OnDestroy();
}

void FlutterWindow::OnCaptionButtonVisualState(int hovered_button,
                                               int pressed_button) {
  if (!caption_visual_channel_) return;
  auto state = std::make_unique<flutter::EncodableValue>(
      flutter::EncodableMap{
          {flutter::EncodableValue("hovered"),
           flutter::EncodableValue(hovered_button)},
          {flutter::EncodableValue("pressed"),
           flutter::EncodableValue(pressed_button)},
          {flutter::EncodableValue("maximized"),
           flutter::EncodableValue(IsZoomed(GetHandle()) != FALSE)},
      });
  caption_visual_channel_->InvokeMethod("update", std::move(state));
}

void FlutterWindow::OnSystemBackdropActiveChanged(bool active) {
  if (!backdrop_channel_) return;
  backdrop_channel_->InvokeMethod(
      "activeChanged",
      std::make_unique<flutter::EncodableValue>(flutter::EncodableValue(active)));
}

LRESULT FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                                      WPARAM const wparam,
                                      LPARAM const lparam) noexcept {
    switch (message) {
    case WM_TIMER:
      if (wparam == kShowWindowFallbackTimer) {
        KillTimer(hwnd, kShowWindowFallbackTimer);
        Show();
        return 0;
      }
      break;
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

  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) return *result;
  }

  if (message == WM_FONTCHANGE && flutter_controller_) {
    flutter_controller_->engine()->ReloadSystemFonts();
  }
  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
