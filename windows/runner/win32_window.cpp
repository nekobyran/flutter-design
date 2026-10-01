#include "win32_window.h"

#include <dwmapi.h>
#include <flutter_windows.h>
#include <windowsx.h>

#include "resource.h"
#include "windows_shell_contract.h"

namespace {

#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE
#define DWMWA_USE_IMMERSIVE_DARK_MODE 20
#endif

#ifndef DWMWA_SYSTEMBACKDROP_TYPE
#define DWMWA_SYSTEMBACKDROP_TYPE 38
#endif

#ifndef DWMWA_CAPTION_COLOR
#define DWMWA_CAPTION_COLOR 35
#endif

#ifndef WM_NCUAHDRAWCAPTION
#define WM_NCUAHDRAWCAPTION 0x00AE
#endif

#ifndef WM_NCUAHDRAWFRAME
#define WM_NCUAHDRAWFRAME 0x00AF
#endif

constexpr const wchar_t kWindowClassName[] = L"FLUTTER_RUNNER_WIN32_WINDOW";
constexpr DWORD kCustomFrameWindowStyle = WS_OVERLAPPEDWINDOW & ~WS_CAPTION;
constexpr const wchar_t kChildWindowProperty[] = L"FlutterWin32Window";
constexpr const wchar_t kGetPreferredBrightnessRegKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize";
constexpr const wchar_t kGetPreferredBrightnessRegValue[] = L"AppsUseLightTheme";

static int g_active_window_count = 0;
using EnableNonClientDpiScaling = BOOL __stdcall(HWND hwnd);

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
  const int border = Scale(windows_shell::kResizeBorderLogicalWidth, scale_factor);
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
  const int title_bar_height = Scale(windows_shell::kTitleBarLogicalHeight, scale_factor);
  if (point.y < 0 || point.y >= title_bar_height || point.x < 0) {
    return HTCLIENT;
  }

  RECT client_rect{};
  if (!GetClientRect(hwnd, &client_rect)) {
    return HTCLIENT;
  }
  const int button_width = Scale(windows_shell::kCaptionButtonLogicalWidth, scale_factor);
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
         GetSystemMetrics(SM_REMOTESESSION) == 0 &&
         !IsHighContrastEnabled();
}

void ExtendFrameIntoClientArea(HWND hwnd, bool full_window) {
  // System backdrop requires the DWM frame across the full client area.
  // The opaque/high-contrast fallback is entirely Flutter-painted, so do not
  // keep a legacy glass/title-bar margin alive underneath it.
  MARGINS margins =
      full_window ? MARGINS{-1, -1, -1, -1} : MARGINS{0, 0, 0, 0};
  DwmExtendFrameIntoClientArea(hwnd, &margins);
}

// DWMSBT_* backdrop types and DWMWA_COLOR_NONE.
//
// The system material is the primary path: it is the only one that follows the
// desktop wallpaper with a real blur. The accent brush below is the secondary
// path for hosts whose DWM rejects the backdrop attribute; it paints a flat
// tint instead of a blur there, so it must never stay armed underneath a live
// system material.
constexpr int kDwmSystemBackdropNone = 1;
constexpr int kDwmSystemBackdropMica = 2;
constexpr int kDwmSystemBackdropAcrylic = 3;

// DWMWA_COLOR_NONE -- keeps the DWM caption band fully transparent so the
// Flutter-drawn 32dp title bar stays the only caption surface.
constexpr COLORREF kDwmColorNone = 0xFFFFFFFE;

bool SetSystemBackdropType(HWND hwnd, int type) {
  return SUCCEEDED(DwmSetWindowAttribute(hwnd, DWMWA_SYSTEMBACKDROP_TYPE, &type,
                                         sizeof(type)));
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

// WCA_ACCENT_POLICY -- undocumented but stable since Windows 10 1803.
constexpr int kWindowCompositionAttributeAccentPolicy = 19;

using SetWindowCompositionAttributeFn =
    BOOL(WINAPI*)(HWND, WINDOW_COMPOSITION_ATTRIBUTE_DATA*);

bool SetClientAreaAcrylic(HWND hwnd, bool enabled) {
  const HMODULE user32_module = GetModuleHandleW(L"user32.dll");
  if (!user32_module) return false;
  const auto set_window_composition_attribute =
      reinterpret_cast<SetWindowCompositionAttributeFn>(
          GetProcAddress(user32_module, "SetWindowCompositionAttribute"));
  if (!set_window_composition_attribute) return false;

  ACCENT_POLICY policy{};
  policy.accent_state =
      enabled ? kAccentEnableAcrylicBlurBehind : kAccentDisabled;
  // flags=2 is the documented acrylic recipe; the gradient is kept almost
  // fully transparent so Flutter's own surface tint stays in control.
  policy.flags = enabled ? 2 : 0;
  policy.gradient_color = enabled ? 0x01000000 : 0;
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

void EnableFullDpiSupportIfAvailable(HWND hwnd) {
  HMODULE user32_module = LoadLibraryA("User32.dll");
  if (!user32_module) return;
  auto enable_non_client_dpi_scaling =
      reinterpret_cast<EnableNonClientDpiScaling*>(
          GetProcAddress(user32_module, "EnableNonClientDpiScaling"));
  if (enable_non_client_dpi_scaling) {
    enable_non_client_dpi_scaling(hwnd);
  }
  FreeLibrary(user32_module);
}

}  // namespace

class WindowClassRegistrar {
 public:
  static WindowClassRegistrar* GetInstance() {
    if (!instance_) instance_ = new WindowClassRegistrar();
    return instance_;
  }

  const wchar_t* GetWindowClass() {
    if (!class_registered_) {
      WNDCLASS window_class{};
      window_class.hCursor = LoadCursor(nullptr, IDC_ARROW);
      window_class.lpszClassName = kWindowClassName;
            // Flutter owns the client raster. CS_HREDRAW/CS_VREDRAW force a full
      // invalidation during every resize step and can expose a transient
      // fallback frame behind the child surface.
      window_class.style = 0;

      window_class.hInstance = GetModuleHandle(nullptr);
      window_class.hIcon =
          LoadIcon(window_class.hInstance, MAKEINTRESOURCE(IDI_APP_ICON));
      window_class.hbrBackground = nullptr;
      window_class.lpfnWndProc = Win32Window::WndProc;
      RegisterClass(&window_class);
      class_registered_ = true;
    }
    return kWindowClassName;
  }

  void UnregisterWindowClass() {
    UnregisterClass(kWindowClassName, nullptr);
    class_registered_ = false;
  }

 private:
  WindowClassRegistrar() = default;
  static WindowClassRegistrar* instance_;
  bool class_registered_ = false;
};

WindowClassRegistrar* WindowClassRegistrar::instance_ = nullptr;

Win32Window::Win32Window() { ++g_active_window_count; }

Win32Window::~Win32Window() {
  --g_active_window_count;
  Destroy();
}

bool Win32Window::Create(const std::wstring& title, const Point& origin,
                         const Size& size) {
  Destroy();

  destroy_notified_ = false;
  system_backdrop_active_ = false;
  system_backdrop_configured_ = false;
    frame_extension_configured_ = false;
  frame_extension_full_window_ = false;
  window_maximized_state_configured_ = false;


    const POINT target_point = {static_cast<LONG>(origin.x),
                              static_cast<LONG>(origin.y)};

  HMONITOR monitor = MonitorFromPoint(target_point, MONITOR_DEFAULTTONEAREST);
    const double scale_factor = FlutterDesktopGetDpiForMonitor(monitor) / 96.0;
  HWND window = CreateWindow(
      WindowClassRegistrar::GetInstance()->GetWindowClass(), title.c_str(),
      kCustomFrameWindowStyle, Scale(origin.x, scale_factor),
      Scale(origin.y, scale_factor), Scale(size.width, scale_factor),

      Scale(size.height, scale_factor), nullptr, nullptr,
      GetModuleHandle(nullptr), this);
  if (!window) {
    Destroy();
    return false;
  }

        UpdateTheme(window);
  UpdateFrameExtension();




  if (!OnCreate()) {
    Destroy();
    return false;
  }
  return true;
}

bool Win32Window::Show() { return ShowWindow(window_handle_, SW_SHOWNORMAL); }

LRESULT CALLBACK Win32Window::WndProc(HWND const window, UINT const message,
                                      WPARAM const wparam,
                                      LPARAM const lparam) noexcept {
  if (message == WM_NCCREATE) {
    auto create_struct = reinterpret_cast<CREATESTRUCT*>(lparam);
    auto that = static_cast<Win32Window*>(create_struct->lpCreateParams);
    SetWindowLongPtr(window, GWLP_USERDATA,
                     reinterpret_cast<LONG_PTR>(that));
    EnableFullDpiSupportIfAvailable(window);
    that->window_handle_ = window;
  } else if (Win32Window* that = GetThisFromHandle(window)) {
    return that->MessageHandler(window, message, wparam, lparam);
  }
  return DefWindowProc(window, message, wparam, lparam);
}

LRESULT CALLBACK Win32Window::ChildWndProc(HWND const window,
                                           UINT const message,
                                           WPARAM const wparam,
                                           LPARAM const lparam) noexcept {
  auto that = reinterpret_cast<Win32Window*>(
      GetProp(window, kChildWindowProperty));
  if (that) {
    return that->ChildMessageHandler(window, message, wparam, lparam);
  }
  return DefWindowProc(window, message, wparam, lparam);
}

LRESULT Win32Window::ChildMessageHandler(HWND window, UINT const message,
                                         WPARAM const wparam,
                                         LPARAM const lparam) noexcept {
  if (window_handle_ && message == WM_NCHITTEST &&
      HitTestWindowFrame(window_handle_, lparam) != HTCLIENT) {
    return HTTRANSPARENT;
  }
  return original_child_wndproc_
             ? CallWindowProc(original_child_wndproc_, window, message, wparam,
                              lparam)
             : DefWindowProc(window, message, wparam, lparam);
}

LRESULT Win32Window::MessageHandler(HWND hwnd, UINT const message,
                                    WPARAM const wparam,
                                    LPARAM const lparam) noexcept {
  switch (message) {
            case WM_NCCALCSIZE:
      return 0;
    case WM_NCACTIVATE:
      // Suppress Windows' default non-client activation repaint. Without this,
      // DWM/DefWindowProc can briefly draw the legacy resize frame before the
      // Flutter client surface presents, which looks like a Windows 98 border
      // flash during startup, focus changes, or Snap transitions.
      return TRUE;
    case WM_NCPAINT:
    case WM_NCUAHDRAWCAPTION:
    case WM_NCUAHDRAWFRAME:
      return 0;
  }

  if (message == WM_NCHITTEST) {
    return HitTestWindowFrame(hwnd, lparam);
  }

  // The caption buttons stay owned by Windows. This block only mirrors the
  // highlight the frame paints, and every message falls through to
  // DwmDefWindowProc/DefWindowProc so the system still runs the press loop,
  // the click command and the Snap flyout itself.
  //
  // Do not "route" the command here: a hand-rolled SetCapture is silently
  // dropped when the message arrives from a thread that does not own the
  // foreground window, which latched the pressed state with no capture and no
  // matching release -- the probabilistic dead click.
  const int caption_button = CaptionButtonIdFromHit(wparam);
  switch (message) {
    case WM_NCMOUSEMOVE:
    case WM_NCMOUSEHOVER: {
      TRACKMOUSEEVENT tracking{sizeof(TRACKMOUSEEVENT), TME_NONCLIENT | TME_LEAVE,
                               hwnd, HOVER_DEFAULT};
      TrackMouseEvent(&tracking);
      SetCaptionButtonVisualState(caption_button, caption_pressed_button_);
      break;
    }
    case WM_NCLBUTTONDOWN:
      if (caption_button != 0) {
        caption_pressed_button_ = caption_button;
        SetCaptionButtonVisualState(caption_button, caption_button);
      }
      break;
    case WM_NCLBUTTONUP:
      SetCaptionButtonVisualState(caption_button, 0);
      break;
    case WM_NCMOUSELEAVE:
      SetCaptionButtonVisualState(0, 0);
      break;
    case WM_NCRBUTTONUP:
      if (wparam == HTCAPTION) {
        ShowSystemMenu(hwnd, lparam);
        return 0;
      }
      break;
  }

  LRESULT dwm_result = 0;
  if (DwmDefWindowProc(hwnd, message, wparam, lparam, &dwm_result)) {
    return dwm_result;
  }

  switch (message) {
    case WM_ERASEBKGND:
      return 1;
    case WM_GETMINMAXINFO: {
      auto info = reinterpret_cast<MINMAXINFO*>(lparam);
      const double scale_factor = FlutterDesktopGetDpiForHWND(hwnd) / 96.0;
      info->ptMinTrackSize.x = Scale(windows_shell::kMinimumWindowLogicalWidth, scale_factor);
      info->ptMinTrackSize.y = Scale(windows_shell::kMinimumWindowLogicalHeight, scale_factor);

      MONITORINFO monitor_info{sizeof(MONITORINFO)};
      HMONITOR monitor = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
      if (GetMonitorInfo(monitor, &monitor_info)) {
        info->ptMaxPosition.x =
            monitor_info.rcWork.left - monitor_info.rcMonitor.left;
        info->ptMaxPosition.y =
            monitor_info.rcWork.top - monitor_info.rcMonitor.top;
        info->ptMaxSize.x = monitor_info.rcWork.right - monitor_info.rcWork.left;
        info->ptMaxSize.y = monitor_info.rcWork.bottom - monitor_info.rcWork.top;
      }
      return 0;
    }
        case WM_DESTROY:
      DetachChildContent();
      window_handle_ = nullptr;
      NotifyDestroyedOnce();
      if (quit_on_close_) PostQuitMessage(0);
      return 0;
    case WM_DPICHANGED: {

      auto rect = reinterpret_cast<RECT*>(lparam);
      SetWindowPos(hwnd, nullptr, rect->left, rect->top,
                   rect->right - rect->left, rect->bottom - rect->top,
                   SWP_NOZORDER | SWP_NOACTIVATE);
            // Both full-window Acrylic (-1 margins) and the opaque fallback
      // (zero margins) are DPI invariant. Do not touch DWM during DPI resize.
      return 0;

    }

    case WM_SIZE: {
      const RECT rect = GetClientArea();
      if (child_content_) {
                SetWindowPos(
            child_content_, nullptr, rect.left, rect.top,
            rect.right - rect.left, rect.bottom - rect.top,
            SWP_NOZORDER | SWP_NOACTIVATE);

      }
      const bool maximized = IsZoomed(hwnd) != FALSE;
      if (!window_maximized_state_configured_ ||
          maximized != window_maximized_) {
        window_maximized_ = maximized;
        window_maximized_state_configured_ = true;
        windows_shell::UpdateRoundedCornerPreference(hwnd);
        SetCaptionButtonVisualState(caption_hovered_button_,
                                    caption_pressed_button_, true);
      }
      return 0;
    }
    case WM_ACTIVATE:
      // Activation can fire repeatedly while Windows moves focus between the
      // parent HWND and Flutter child. Do not touch DWM here: doing so causes
      // a transient fallback frame and visible flashing on some machines.
      if (LOWORD(wparam) != WA_INACTIVE && child_content_) {
        SetFocus(child_content_);
      }
      return 0;
            case WM_THEMECHANGED:
      // Theme paints can arrive while DWM is already presenting the current
      // backdrop. Refresh caption colors only; do not renegotiate the backdrop
      // or frame extension unless composition/high-contrast actually changes.
      UpdateTheme(hwnd);
      return 0;

    case WM_SETTINGCHANGE:

      if (wparam == SPI_SETHIGHCONTRAST) {
        UpdateTheme(hwnd);
        ReapplySystemBackdrop();
        return 0;
      }
      if (lparam != 0 &&
          wcscmp(reinterpret_cast<LPCWSTR>(lparam), L"ImmersiveColorSet") == 0) {
        // Color-scheme changes repaint caption visuals but do not require a
        // backdrop renegotiation or DWM frame reset.
        UpdateTheme(hwnd);
        return 0;
      }
      break;
    case WM_DWMCOLORIZATIONCOLORCHANGED:
      UpdateTheme(hwnd);
      return 0;
        case WM_DWMCOMPOSITIONCHANGED:
      // Composition availability genuinely changed, so this is one of the
      // few messages that is allowed to renegotiate Acrylic/backdrop state.
      system_backdrop_configured_ = false;
      frame_extension_configured_ = false;
      ReapplySystemBackdrop();
      return 0;
  }


  return DefWindowProc(hwnd, message, wparam, lparam);
}

void Win32Window::Destroy() {
  DetachChildContent();
  const HWND window = window_handle_;
  if (window && IsWindow(window)) DestroyWindow(window);
  window_handle_ = nullptr;
  NotifyDestroyedOnce();
  if (g_active_window_count == 0) {
    WindowClassRegistrar::GetInstance()->UnregisterWindowClass();
  }
}

void Win32Window::DetachChildContent() {
  if (child_content_ && original_child_wndproc_ && IsWindow(child_content_)) {
    SetWindowLongPtr(child_content_, GWLP_WNDPROC,
                     reinterpret_cast<LONG_PTR>(original_child_wndproc_));
    RemoveProp(child_content_, kChildWindowProperty);
  }
  original_child_wndproc_ = nullptr;
  child_content_ = nullptr;
}

void Win32Window::NotifyDestroyedOnce() {
  if (destroy_notified_) return;
  destroy_notified_ = true;
  OnDestroy();
}

Win32Window* Win32Window::GetThisFromHandle(HWND const window) noexcept {
  return reinterpret_cast<Win32Window*>(
      GetWindowLongPtr(window, GWLP_USERDATA));
}

void Win32Window::SetChildContent(HWND content) {
  DetachChildContent();
  child_content_ = content;
  SetParent(content, window_handle_);
  SetProp(content, kChildWindowProperty, this);
  original_child_wndproc_ = reinterpret_cast<WNDPROC>(
      SetWindowLongPtr(content, GWLP_WNDPROC,
                       reinterpret_cast<LONG_PTR>(Win32Window::ChildWndProc)));
  const RECT frame = GetClientArea();
    SetWindowPos(
      content, nullptr, frame.left, frame.top, frame.right - frame.left,
      frame.bottom - frame.top, SWP_NOZORDER | SWP_NOACTIVATE);

  SetFocus(child_content_);
}

RECT Win32Window::GetClientArea() {
  RECT frame{};
  GetClientRect(window_handle_, &frame);
  return frame;
}

HWND Win32Window::GetHandle() { return window_handle_; }

bool Win32Window::IsSystemBackdropSupported() const {
  return window_handle_ && IsBackdropEnvironmentAvailable();
}

bool Win32Window::SetSystemBackdropEnabled(bool enabled) {
  system_backdrop_requested_ = enabled;
  return ReapplySystemBackdrop();
}

bool Win32Window::IsSystemBackdropActive() const {
  return system_backdrop_active_;
}

bool Win32Window::ReapplySystemBackdrop() {
  if (!window_handle_) return false;

  const bool should_enable =
      system_backdrop_requested_ && IsBackdropEnvironmentAvailable();
  // WM_ACTIVATE/WM_SIZE can arrive in bursts while a Windows window is being
  // focused, resized, or snapped. Re-applying DWM frame extension for every
  // one of those messages causes a visible non-client repaint/flicker on
  // older Windows themes and during Flutter surface composition. Only touch
  // DWM when the requested active state actually changes (or on first setup).
  if (system_backdrop_configured_ &&
      system_backdrop_active_ == should_enable) {
    return system_backdrop_requested_ ? system_backdrop_active_ : true;
  }

  const bool previous_active = system_backdrop_active_;

  // The DWM frame has to span the client area before the backdrop attribute is
  // set, otherwise the material is confined to the (zero-height) caption band.
  // The window draws its own 32dp title bar, so the DWM caption band is
  // suppressed and the immersive dark-mode flag is re-synchronised with the
  // system preference in the same order the compositor expects.
  //
  // The composition accent policy is cleared *first*. It is the legacy way to
  // paint the window, and arming it after the backdrop silently replaces the
  // system material with a flat, almost opaque tint.
  if (should_enable) {
    SetClientAreaAcrylic(window_handle_, false);
    ExtendFrameIntoClientArea(window_handle_, true);
    UpdateTheme(window_handle_);
    COLORREF caption_color = kDwmColorNone;
    DwmSetWindowAttribute(window_handle_, DWMWA_CAPTION_COLOR, &caption_color,
                          sizeof(caption_color));
  } else {
    SetClientAreaAcrylic(window_handle_, false);
    SetSystemBackdropType(window_handle_, kDwmSystemBackdropNone);
    ExtendFrameIntoClientArea(window_handle_, false);
  }
  frame_extension_configured_ = true;
  frame_extension_full_window_ = should_enable;

  bool material_applied = false;
  if (should_enable) {
    material_applied =
        SetSystemBackdropType(window_handle_, kDwmSystemBackdropAcrylic) ||
        SetSystemBackdropType(window_handle_, kDwmSystemBackdropMica);
    if (!material_applied) {
      // Hosts whose DWM rejects the backdrop attribute keep the flat accent
      // brush instead of falling back to a fully opaque window.
      material_applied = SetClientAreaAcrylic(window_handle_, true);
    }
  }
  system_backdrop_active_ = should_enable && material_applied;
  system_backdrop_configured_ = true;

  if (should_enable && !system_backdrop_active_) {
    // No usable material on this host: collapse back to the fully
    // Flutter-painted opaque surface instead of an unblurred transparent hole.
    ExtendFrameIntoClientArea(window_handle_, false);
    frame_extension_full_window_ = false;
  }

  if (system_backdrop_active_ != previous_active) {
    OnSystemBackdropActiveChanged(system_backdrop_active_);
  }
    return system_backdrop_requested_ ? system_backdrop_active_ : true;
}


void Win32Window::UpdateFrameExtension(bool force) {
  if (!window_handle_) return;

    const bool full_window = system_backdrop_active_;
  if (!force && frame_extension_configured_ &&
      frame_extension_full_window_ == full_window) {
    return;
  }

  ExtendFrameIntoClientArea(window_handle_, full_window);
  frame_extension_configured_ = true;
  frame_extension_full_window_ = full_window;

}

void Win32Window::SetQuitOnClose(bool quit_on_close) {
  quit_on_close_ = quit_on_close;
}


bool Win32Window::OnCreate() { return true; }

void Win32Window::OnDestroy() {}

void Win32Window::OnCaptionButtonVisualState(int hovered_button,
                                             int pressed_button) {}

void Win32Window::OnSystemBackdropActiveChanged(bool active) {}

void Win32Window::SetCaptionButtonVisualState(int hovered_button,
                                              int pressed_button, bool force) {
  if (!force && caption_hovered_button_ == hovered_button &&
      caption_pressed_button_ == pressed_button) {
    return;
  }
  caption_hovered_button_ = hovered_button;
  caption_pressed_button_ = pressed_button;
  OnCaptionButtonVisualState(hovered_button, pressed_button);
}

void Win32Window::UpdateTheme(HWND const window) {
  windows_shell::UpdateRoundedCornerPreference(window);
  DWORD light_mode = 1;
  DWORD light_mode_size = sizeof(light_mode);
  if (RegGetValue(HKEY_CURRENT_USER, kGetPreferredBrightnessRegKey,
                  kGetPreferredBrightnessRegValue, RRF_RT_REG_DWORD, nullptr,
                  &light_mode, &light_mode_size) == ERROR_SUCCESS) {
    BOOL enable_dark_mode = light_mode == 0;
    DwmSetWindowAttribute(window, DWMWA_USE_IMMERSIVE_DARK_MODE,
                          &enable_dark_mode, sizeof(enable_dark_mode));
  }
}
