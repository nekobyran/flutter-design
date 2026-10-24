#include "window_chrome_host.h"

#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>

#include <commctrl.h>
#include <dwmapi.h>
#include <windowsx.h>

#include <iterator>
#include <string>

#include "windows_shell_contract.h"

namespace flutter_design_windows {
namespace {

#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE
#define DWMWA_USE_IMMERSIVE_DARK_MODE 20
#endif

#ifndef WM_NCUAHDRAWCAPTION
#define WM_NCUAHDRAWCAPTION 0x00AE
#endif

#ifndef WM_NCUAHDRAWFRAME
#define WM_NCUAHDRAWFRAME 0x00AF
#endif

constexpr UINT_PTR kTopLevelSubclassId = 0x4644;
constexpr UINT_PTR kChildSubclassId = 0x4643;
constexpr const wchar_t kChildWindowProperty[] =
    L"FlutterDesignWindowChromeHost";

constexpr const wchar_t kGetPreferredBrightnessRegKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize";
constexpr const wchar_t kGetPreferredBrightnessRegValue[] =
    L"AppsUseLightTheme";

int Scale(int source, double scale_factor) {
  return static_cast<int>(source * scale_factor);
}

int CaptionButtonIdFromHit(WPARAM hit) {
  switch (hit) {
    case HTMINBUTTON:
      return 1;
    case HTMAXBUTTON:
      return 2;
    case HTCLOSE:
      return 3;
    default:
      return 0;
  }
}

LRESULT HitTestResizeBorder(HWND hwnd, LPARAM lparam) {
  if (!hwnd || IsZoomed(hwnd)) {
    return HTCLIENT;
  }

  POINT point = {GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
  RECT rect{};
  if (!GetWindowRect(hwnd, &rect)) {
    return HTCLIENT;
  }

  const double scale_factor = FlutterDesktopGetDpiForHWND(hwnd) / 96.0;
  const int border =
      Scale(windows_shell::kResizeBorderLogicalWidth, scale_factor);
  const bool left = point.x >= rect.left && point.x < rect.left + border;
  const bool right = point.x < rect.right && point.x >= rect.right - border;
  const bool top = point.y >= rect.top && point.y < rect.top + border;
  const bool bottom = point.y < rect.bottom && point.y >= rect.bottom - border;

  if (top && left) return HTTOPLEFT;
  if (top && right) return HTTOPRIGHT;
  if (bottom && left) return HTBOTTOMLEFT;
  if (bottom && right) return HTBOTTOMRIGHT;
  if (left) return HTLEFT;
  if (right) return HTRIGHT;
  if (top) return HTTOP;
  if (bottom) return HTBOTTOM;
  return HTCLIENT;
}

LRESULT HitTestWindowFrame(HWND hwnd, LPARAM lparam) {
  const LRESULT resize_hit = HitTestResizeBorder(hwnd, lparam);
  if (resize_hit != HTCLIENT) {
    return resize_hit;
  }

  POINT point = {GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
  ScreenToClient(hwnd, &point);
  const double scale_factor = FlutterDesktopGetDpiForHWND(hwnd) / 96.0;
  const int title_bar_height =
      Scale(windows_shell::kTitleBarLogicalHeight, scale_factor);
  if (point.y < 0 || point.y >= title_bar_height || point.x < 0) {
    return HTCLIENT;
  }

  RECT client_rect{};
  if (!GetClientRect(hwnd, &client_rect)) {
    return HTCLIENT;
  }
  const int button_width =
      Scale(windows_shell::kCaptionButtonLogicalWidth, scale_factor);
  const int caption_left =
      client_rect.right - button_width * windows_shell::kCaptionButtonCount;
  if (point.x >= caption_left && point.x < client_rect.right) {
    const int button_index = (point.x - caption_left) / button_width;
    if (button_index == 0) return HTMINBUTTON;
    if (button_index == 1) return HTMAXBUTTON;
    return HTCLOSE;
  }

  return HTCAPTION;
}

bool IsWindows11SystemBackdropBuild() {
  using RtlGetVersion = LONG(WINAPI*)(OSVERSIONINFOW*);
  const HMODULE module = GetModuleHandleW(L"ntdll.dll");
  if (!module) return false;
  const auto rtl_get_version =
      reinterpret_cast<RtlGetVersion>(GetProcAddress(module, "RtlGetVersion"));
  if (!rtl_get_version) return false;

  OSVERSIONINFOW version_info{};
  version_info.dwOSVersionInfoSize = sizeof(version_info);
  return rtl_get_version(&version_info) == 0 &&
         version_info.dwMajorVersion >= 10 &&
         version_info.dwBuildNumber >= 22621;
}

bool IsHighContrastEnabled() {
  HIGHCONTRASTW high_contrast{};
  high_contrast.cbSize = sizeof(high_contrast);
  return SystemParametersInfoW(SPI_GETHIGHCONTRAST, sizeof(high_contrast),
                               &high_contrast, 0) != FALSE &&
         (high_contrast.dwFlags & HCF_HIGHCONTRASTON) != 0;
}

bool IsBackdropEnvironmentAvailable() {
  BOOL composition_enabled = FALSE;
  return IsWindows11SystemBackdropBuild() &&
         DwmIsCompositionEnabled(&composition_enabled) == S_OK &&
         composition_enabled != FALSE &&
         GetSystemMetrics(SM_REMOTESESSION) == 0 && !IsHighContrastEnabled();
}

bool IsSystemDarkModeActive() {
  DWORD light_mode = 1;
  DWORD light_mode_size = sizeof(light_mode);
  if (RegGetValue(HKEY_CURRENT_USER, kGetPreferredBrightnessRegKey,
                  kGetPreferredBrightnessRegValue, RRF_RT_REG_DWORD, nullptr,
                  &light_mode, &light_mode_size) != ERROR_SUCCESS) {
    return false;
  }
  return light_mode == 0;
}

std::string DesktopWallpaperPath() {
  wchar_t path[MAX_PATH * 4] = {};
  if (!SystemParametersInfoW(SPI_GETDESKWALLPAPER, std::size(path), path, 0)) {
    return {};
  }
  const int utf8_length = ::WideCharToMultiByte(CP_UTF8, 0, path, -1, nullptr,
                                                0, nullptr, nullptr);
  if (utf8_length <= 1) return {};
  std::string utf8(static_cast<size_t>(utf8_length - 1), '\0');
  ::WideCharToMultiByte(CP_UTF8, 0, path, -1, utf8.data(), utf8_length - 1,
                        nullptr, nullptr);
  return utf8;
}

// DWM drops the composed frame shadow when the non-client band is collapsed,
// so one extended pixel keeps the window shadow without handing DWM the client
// area as glass. The material itself is owned by the accent brush below.
void ExtendFrameIntoClientArea(HWND hwnd) {
  MARGINS margins = MARGINS{0, 0, 1, 0};
  DwmExtendFrameIntoClientArea(hwnd, &margins);
  SetWindowPos(hwnd, nullptr, 0, 0, 0, 0,
               SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_NOMOVE | SWP_NOSIZE |
                   SWP_FRAMECHANGED);
}

enum ACCENT_STATE {
  kAccentDisabled = 0,
  kAccentEnableAcrylicBlurBehind = 4,
};

struct ACCENT_POLICY {
  int accent_state;
  int flags;
  int gradient_color;
  int animation_id;
};

struct WINDOW_COMPOSITION_ATTRIBUTE_DATA {
  int attribute;
  void* data;
  unsigned long data_size;
};

constexpr int kWindowCompositionAttributeAccentPolicy = 19;
constexpr int kAcrylicTintDark = 0x33161419;
constexpr int kAcrylicTintLight = 0x33F2F0F6;

using SetWindowCompositionAttributeFn =
    BOOL(WINAPI*)(HWND, WINDOW_COMPOSITION_ATTRIBUTE_DATA*);

bool SetClientAreaAcrylic(HWND hwnd, bool enabled, int gradient_color) {
  const HMODULE user32_module = GetModuleHandleW(L"user32.dll");
  if (!user32_module) return false;
  const auto set_window_composition_attribute =
      reinterpret_cast<SetWindowCompositionAttributeFn>(
          GetProcAddress(user32_module, "SetWindowCompositionAttribute"));
  if (!set_window_composition_attribute) return false;

  ACCENT_POLICY policy{};
  policy.accent_state =
      enabled ? kAccentEnableAcrylicBlurBehind : kAccentDisabled;
  policy.flags = 2;
  policy.gradient_color = enabled ? gradient_color : 0;
  policy.animation_id = 0;

  WINDOW_COMPOSITION_ATTRIBUTE_DATA data{};
  data.attribute = kWindowCompositionAttributeAccentPolicy;
  data.data = &policy;
  data.data_size = sizeof(policy);
  return set_window_composition_attribute(hwnd, &data) != FALSE;
}

void ShowSystemMenu(HWND hwnd, LPARAM lparam) {
  HMENU menu = GetSystemMenu(hwnd, FALSE);
  if (!menu) return;
  const UINT command = TrackPopupMenu(
      menu, TPM_RETURNCMD | TPM_RIGHTBUTTON, GET_X_LPARAM(lparam),
      GET_Y_LPARAM(lparam), 0, hwnd, nullptr);
  if (command != 0) {
    PostMessage(hwnd, WM_SYSCOMMAND, command, 0);
  }
}

}  // namespace

WindowChromeHost::WindowChromeHost(flutter::BinaryMessenger* messenger)
    : caption_channel_(messenger, windows_shell::kCaptionVisualChannel,
                       &flutter::StandardMethodCodec::GetInstance()),
      backdrop_channel_(messenger, windows_shell::kBackdropChannel,
                        &flutter::StandardMethodCodec::GetInstance()) {
  backdrop_channel_.SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        const std::string& method = call.method_name();
        if (method == "isSupported") {
          result->Success(flutter::EncodableValue(IsBackdropSupported()));
          return;
        }
        if (method == "wallpaperPath") {
          result->Success(flutter::EncodableValue(DesktopWallpaperPath()));
          return;
        }
        if (method == "setEnabled") {
          const auto* arguments =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (!arguments) {
            result->Error("INVALID_ARGUMENT", "arguments must be a map");
            return;
          }
          const auto enabled_it =
              arguments->find(flutter::EncodableValue("enabled"));
          const auto dark_it =
              arguments->find(flutter::EncodableValue("dark"));
          const auto* enabled =
              enabled_it == arguments->end()
                  ? nullptr
                  : std::get_if<bool>(&enabled_it->second);
          const auto* dark = dark_it == arguments->end()
                                 ? nullptr
                                 : std::get_if<bool>(&dark_it->second);
          if (!enabled || !dark) {
            result->Error("INVALID_ARGUMENT",
                          "enabled and dark must be booleans");
            return;
          }
          result->Success(
              flutter::EncodableValue(SetBackdropEnabled(*enabled, *dark)));
          return;
        }
        result->NotImplemented();
      });
}

WindowChromeHost::~WindowChromeHost() {
  // The registrar owns this host, and the engine disconnects the messenger
  // before destroying plugins, so the destructor only releases native hooks
  // and other resources. The engine owns the message handlers.
  Detach();
}

void WindowChromeHost::AttachTo(HWND top_level) {
  if (top_level == nullptr || top_level == top_level_) {
    return;
  }
  if (top_level_ != nullptr) {
    RemoveWindowSubclass(top_level_, TopLevelSubclassProc,
                         kTopLevelSubclassId);
  }
  top_level_ = top_level;
  SetWindowSubclass(top_level_, TopLevelSubclassProc, kTopLevelSubclassId,
                    reinterpret_cast<DWORD_PTR>(this));
  material_dark_ = IsSystemDarkModeActive();
  ApplyChrome();
}

void WindowChromeHost::AttachChild(HWND child_view) {
  if (child_view == nullptr || child_view == child_view_) {
    return;
  }
  if (child_view_ != nullptr) {
    RemoveWindowSubclass(child_view_, ChildSubclassProc, kChildSubclassId);
  }
  child_view_ = child_view;
  SetProp(child_view_, kChildWindowProperty,
          reinterpret_cast<HANDLE>(this));
  SetWindowSubclass(child_view_, ChildSubclassProc, kChildSubclassId,
                    reinterpret_cast<DWORD_PTR>(this));
}

void WindowChromeHost::Detach() {
  if (child_view_ != nullptr) {
    RemoveWindowSubclass(child_view_, ChildSubclassProc, kChildSubclassId);
    RemoveProp(child_view_, kChildWindowProperty);
    child_view_ = nullptr;
  }
  if (top_level_ != nullptr) {
    RemoveWindowSubclass(top_level_, TopLevelSubclassProc,
                         kTopLevelSubclassId);
    top_level_ = nullptr;
  }
}

HWND WindowChromeHost::ResolveTopLevel() {
  if (top_level_ != nullptr) return top_level_;
  if (child_view_ == nullptr) return nullptr;
  HWND root = GetAncestor(child_view_, GA_ROOT);
  if (root != nullptr && root != child_view_) {
    AttachTo(root);
  }
  return top_level_;
}

void WindowChromeHost::ApplyChrome() {
  if (top_level_ == nullptr) return;
  UpdateTheme(material_dark_);
  ExtendFrameIntoClientArea(top_level_);
  frame_extension_configured_ = true;
  SetWindowPos(top_level_, nullptr, 0, 0, 0, 0,
               SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_NOMOVE | SWP_NOSIZE |
                   SWP_FRAMECHANGED);
}

void WindowChromeHost::UpdateTheme(bool dark) {
  if (top_level_ == nullptr) return;
  windows_shell::UpdateRoundedCornerPreference(top_level_);
  BOOL enable_dark_mode = dark ? TRUE : FALSE;
  DwmSetWindowAttribute(top_level_, DWMWA_USE_IMMERSIVE_DARK_MODE,
                        &enable_dark_mode, sizeof(enable_dark_mode));
}

void WindowChromeHost::UpdateCaptionButtons(int hovered, int pressed,
                                            bool force) {
  if (!force && hovered_button_ == hovered && pressed_button_ == pressed) {
    return;
  }
  hovered_button_ = hovered;
  pressed_button_ = pressed;
  if (top_level_ == nullptr) return;

  auto state = std::make_unique<flutter::EncodableValue>(
      flutter::EncodableMap{
          {flutter::EncodableValue("hovered"),
           flutter::EncodableValue(hovered)},
          {flutter::EncodableValue("pressed"),
           flutter::EncodableValue(pressed)},
          {flutter::EncodableValue("maximized"),
           flutter::EncodableValue(IsZoomed(top_level_) != FALSE)},
      });
  caption_channel_.InvokeMethod("update", std::move(state));
}

bool WindowChromeHost::IsBackdropSupported() {
  return ResolveTopLevel() != nullptr && IsBackdropEnvironmentAvailable();
}

bool WindowChromeHost::SetBackdropEnabled(bool enabled, bool dark) {
  backdrop_requested_ = enabled;
  if (material_dark_ != dark) {
    material_dark_ = dark;
    backdrop_configured_ = false;
  }
  return ReapplyBackdrop();
}

bool WindowChromeHost::ReapplyBackdrop() {
  HWND top_level = ResolveTopLevel();
  if (top_level == nullptr) return false;

  const bool should_enable =
      backdrop_requested_ && IsBackdropEnvironmentAvailable();
  if (backdrop_configured_ && backdrop_active_ == should_enable) {
    return backdrop_requested_ ? backdrop_active_ : true;
  }

  const bool previous_active = backdrop_active_;
  const int tint = material_dark_ ? kAcrylicTintDark : kAcrylicTintLight;

  // Fixed order: clear the accent policy, extend the DWM frame, sync the
  // immersive dark-mode flag, then arm the acrylic brush. DWMWA_CAPTION_COLOR
  // stays untouched so DWM does not re-own the collapsed caption band.
  SetClientAreaAcrylic(top_level, false, 0);
  ExtendFrameIntoClientArea(top_level);
  UpdateTheme(material_dark_);
  frame_extension_configured_ = true;

  const bool material_applied =
      should_enable && SetClientAreaAcrylic(top_level, true, tint);
  backdrop_active_ = should_enable && material_applied;
  backdrop_configured_ = true;

  if (should_enable && !backdrop_active_) {
    SetClientAreaAcrylic(top_level, false, 0);
  }
  if (backdrop_active_ != previous_active) {
    NotifyBackdropActive(backdrop_active_);
  }
  return backdrop_requested_ ? backdrop_active_ : true;
}

void WindowChromeHost::NotifyBackdropActive(bool active) {
  backdrop_channel_.InvokeMethod(
      "activeChanged",
      std::make_unique<flutter::EncodableValue>(flutter::EncodableValue(active)));
}

LRESULT CALLBACK WindowChromeHost::TopLevelSubclassProc(
    HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam, UINT_PTR subclass_id,
    DWORD_PTR ref_data) {
  auto* self = reinterpret_cast<WindowChromeHost*>(ref_data);
  if (self == nullptr) {
    return DefSubclassProc(hwnd, message, wparam, lparam);
  }
  return self->HandleTopLevelMessage(hwnd, message, wparam, lparam);
}

LRESULT CALLBACK WindowChromeHost::ChildSubclassProc(HWND hwnd, UINT message,
                                                     WPARAM wparam,
                                                     LPARAM lparam,
                                                     UINT_PTR subclass_id,
                                                     DWORD_PTR ref_data) {
  auto* self = reinterpret_cast<WindowChromeHost*>(ref_data);
  if (self == nullptr) {
    return DefSubclassProc(hwnd, message, wparam, lparam);
  }
  return self->HandleChildMessage(hwnd, message, wparam, lparam);
}

LRESULT WindowChromeHost::HandleChildMessage(HWND hwnd, UINT message,
                                             WPARAM wparam, LPARAM lparam) {
  if (message == WM_NCHITTEST) {
    HWND root = GetAncestor(hwnd, GA_ROOT);
    if (root != nullptr && root != hwnd && top_level_ != nullptr &&
        HitTestWindowFrame(top_level_, lparam) != HTCLIENT) {
      return HTTRANSPARENT;
    }
  }
  return DefSubclassProc(hwnd, message, wparam, lparam);
}

LRESULT WindowChromeHost::HandleTopLevelMessage(HWND hwnd, UINT message,
                                                WPARAM wparam,
                                                LPARAM lparam) {
  if (message == WM_NCHITTEST) {
    return HitTestWindowFrame(hwnd, lparam);
  }

  const int caption_button = CaptionButtonIdFromHit(wparam);
  switch (message) {
    case WM_NCMOUSEMOVE:
    case WM_NCMOUSEHOVER: {
      TRACKMOUSEEVENT tracking{sizeof(TRACKMOUSEEVENT),
                               TME_NONCLIENT | TME_LEAVE, hwnd, HOVER_DEFAULT};
      TrackMouseEvent(&tracking);
      if (pressed_button_ != 0 && caption_button != pressed_button_) {
        pressed_button_ = 0;
      }
      UpdateCaptionButtons(caption_button, pressed_button_);
      break;
    }
    case WM_NCLBUTTONDOWN:
      if (caption_button != 0) {
        pressed_button_ = caption_button;
        UpdateCaptionButtons(caption_button, caption_button);
        return 0;
      }
      break;
    case WM_NCLBUTTONUP: {
      const int pressed = pressed_button_;
      pressed_button_ = 0;
      UpdateCaptionButtons(caption_button, 0);
      if (pressed != 0 && pressed == caption_button) {
        switch (pressed) {
          case 1:
            ShowWindow(hwnd, SW_MINIMIZE);
            break;
          case 2:
            ShowWindow(hwnd, IsZoomed(hwnd) ? SW_RESTORE : SW_MAXIMIZE);
            break;
          case 3:
            PostMessage(hwnd, WM_CLOSE, 0, 0);
            break;
        }
        return 0;
      }
      break;
    }
    case WM_NCMOUSELEAVE:
      pressed_button_ = 0;
      UpdateCaptionButtons(0, 0);
      break;
    case WM_NCRBUTTONUP:
      if (wparam == HTCAPTION) {
        ShowSystemMenu(hwnd, lparam);
        return 0;
      }
      break;
    default:
      break;
  }

  // DWM gets first refusal on every non-client message; collapsing the band
  // before DWM sees it is what makes DWM paint a second caption.
  LRESULT dwm_result = 0;
  if (DwmDefWindowProc(hwnd, message, wparam, lparam, &dwm_result)) {
    return dwm_result;
  }

  switch (message) {
    case WM_NCCALCSIZE:
      return 0;
    case WM_NCACTIVATE:
      // The caption is painted inside the client area and the non-client band
      // is collapsed, so there is no frame to draw. Returning FALSE vetoes the
      // activation change, which keeps this window active and stops an owned
      // modal dialog (for example the native SaveAs dialog) from activating.
      // WM_NCACTIVATE must report TRUE to let the system finish the change.
      if (IsIconic(hwnd)) {
        break;
      }
      return TRUE;
    case WM_NCPAINT:
    case WM_NCUAHDRAWCAPTION:
    case WM_NCUAHDRAWFRAME:
      return 0;
    case WM_ERASEBKGND:
      return 1;
    case WM_GETMINMAXINFO: {
      auto* info = reinterpret_cast<MINMAXINFO*>(lparam);
      const double scale_factor = FlutterDesktopGetDpiForHWND(hwnd) / 96.0;
      info->ptMinTrackSize.x =
          Scale(windows_shell::kMinimumWindowLogicalWidth, scale_factor);
      info->ptMinTrackSize.y =
          Scale(windows_shell::kMinimumWindowLogicalHeight, scale_factor);

      MONITORINFO monitor_info{sizeof(MONITORINFO)};
      HMONITOR monitor = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
      if (GetMonitorInfo(monitor, &monitor_info)) {
        info->ptMaxPosition.x =
            monitor_info.rcWork.left - monitor_info.rcMonitor.left;
        info->ptMaxPosition.y =
            monitor_info.rcWork.top - monitor_info.rcMonitor.top;
        info->ptMaxSize.x =
            monitor_info.rcWork.right - monitor_info.rcWork.left;
        info->ptMaxSize.y =
            monitor_info.rcWork.bottom - monitor_info.rcWork.top;
      }
      return 0;
    }
    case WM_DPICHANGED: {
      auto* rect = reinterpret_cast<RECT*>(lparam);
      SetWindowPos(hwnd, nullptr, rect->left, rect->top,
                   rect->right - rect->left, rect->bottom - rect->top,
                   SWP_NOZORDER | SWP_NOACTIVATE);
      return 0;
    }
    case WM_SIZE: {
      const RECT rect = [hwnd]() {
        RECT client{};
        GetClientRect(hwnd, &client);
        return client;
      }();
      if (child_view_ != nullptr) {
        SetWindowPos(child_view_, nullptr, rect.left, rect.top,
                     rect.right - rect.left, rect.bottom - rect.top,
                     SWP_NOZORDER | SWP_NOACTIVATE);
      }
      if (backdrop_active_) {
        ExtendFrameIntoClientArea(hwnd);
      }
      const bool maximized = IsZoomed(hwnd) != FALSE;
      if (!maximized_configured_ || maximized != maximized_) {
        maximized_ = maximized;
        maximized_configured_ = true;
        windows_shell::UpdateRoundedCornerPreference(hwnd);
        UpdateCaptionButtons(hovered_button_, pressed_button_, true);
      }
      return 0;
    }
    case WM_ACTIVATE:
      if (LOWORD(wparam) != WA_INACTIVE && child_view_ != nullptr) {
        SetFocus(child_view_);
      }
      return 0;
    case WM_THEMECHANGED:
      UpdateTheme(material_dark_);
      return 0;
    case WM_SETTINGCHANGE:
      if (wparam == SPI_SETHIGHCONTRAST) {
        UpdateTheme(material_dark_);
        ReapplyBackdrop();
        return 0;
      }
      if (lparam != 0 &&
          wcscmp(reinterpret_cast<LPCWSTR>(lparam), L"ImmersiveColorSet") == 0) {
        UpdateTheme(material_dark_);
        return 0;
      }
      break;
    case WM_DWMCOLORIZATIONCOLORCHANGED:
      UpdateTheme(material_dark_);
      return 0;
    case WM_DWMCOMPOSITIONCHANGED:
      backdrop_configured_ = false;
      frame_extension_configured_ = false;
      ReapplyBackdrop();
      return 0;
    default:
      break;
  }

  return DefSubclassProc(hwnd, message, wparam, lparam);
}

}  // namespace flutter_design_windows
