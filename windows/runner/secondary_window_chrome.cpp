#include "secondary_window_chrome.h"

#include <commctrl.h>
#include <dwmapi.h>
#include <windowsx.h>

#include <cmath>
#include <utility>

#include "windows_shell_contract.h"

namespace {

constexpr UINT_PTR kTopLevelSubclassId = 0xFD01;
constexpr UINT_PTR kChildSubclassId = 0xFD02;

int Scale(int source, HWND hwnd) {
  const UINT dpi = GetDpiForWindow(hwnd);
  const double scale_factor =
      static_cast<double>(dpi == 0 ? USER_DEFAULT_SCREEN_DPI : dpi) /
      USER_DEFAULT_SCREEN_DPI;
  return static_cast<int>(std::lround(source * scale_factor));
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
  if (!hwnd || IsZoomed(hwnd)) return HTCLIENT;

  POINT point = {GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
  RECT rect{};
  if (!GetWindowRect(hwnd, &rect)) return HTCLIENT;

  const int border =
      Scale(windows_shell::kResizeBorderLogicalWidth, hwnd);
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

LRESULT HitTestWindowFrame(HWND hwnd, LPARAM lparam, bool closable) {
  const LRESULT resize_hit = HitTestResizeBorder(hwnd, lparam);
  if (resize_hit != HTCLIENT) return resize_hit;

  POINT point = {GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
  ScreenToClient(hwnd, &point);
  const int title_bar_height =
      Scale(windows_shell::kTitleBarLogicalHeight, hwnd);
  if (point.y < 0 || point.y >= title_bar_height || point.x < 0) {
    return HTCLIENT;
  }

  RECT client_rect{};
  if (!GetClientRect(hwnd, &client_rect)) return HTCLIENT;
  const int button_width =
      Scale(windows_shell::kCaptionButtonLogicalWidth, hwnd);
  const int caption_left =
      client_rect.right - button_width * windows_shell::kCaptionButtonCount;
  if (point.x >= caption_left && point.x < client_rect.right) {
    const int button_index = (point.x - caption_left) / button_width;
    if (button_index == 0) return HTMINBUTTON;
    if (button_index == 1) return HTMAXBUTTON;
    return closable ? HTCLOSE : HTCLIENT;
  }

  return HTCAPTION;
}

void ShowSystemMenu(HWND hwnd, LPARAM lparam) {
  HMENU menu = GetSystemMenu(hwnd, FALSE);
  if (!menu) return;
  const UINT command = TrackPopupMenu(
      menu, TPM_RETURNCMD | TPM_RIGHTBUTTON, GET_X_LPARAM(lparam),
      GET_Y_LPARAM(lparam), 0, hwnd, nullptr);
  if (command != 0) PostMessage(hwnd, WM_SYSCOMMAND, command, 0);
}

}  // namespace

SecondaryWindowChrome::SecondaryWindowChrome(
    int64_t view_id, HWND window, HWND flutter_child,
    VisualCallback visual_callback, LifecycleCallback lifecycle_callback)
    : view_id_(view_id),
      window_(window),
      flutter_child_(flutter_child),
      visual_callback_(std::move(visual_callback)),
      lifecycle_callback_(std::move(lifecycle_callback)) {}

SecondaryWindowChrome::~SecondaryWindowChrome() {
  Detach();
}

bool SecondaryWindowChrome::Attach() {
  if (attached_ || !window_ || !flutter_child_) return attached_;
  if (!SetWindowSubclass(window_, TopLevelSubclassProc, kTopLevelSubclassId,
                         reinterpret_cast<DWORD_PTR>(this))) {
    return false;
  }
  if (!SetWindowSubclass(flutter_child_, ChildSubclassProc, kChildSubclassId,
                         reinterpret_cast<DWORD_PTR>(this))) {
    RemoveWindowSubclass(window_, TopLevelSubclassProc, kTopLevelSubclassId);
    return false;
  }
  attached_ = true;
  UpdateVisualState(0, 0, true);
  return true;
}

void SecondaryWindowChrome::Detach() {
  if (window_ && IsWindow(window_)) {
    RemoveWindowSubclass(window_, TopLevelSubclassProc, kTopLevelSubclassId);
  }
  if (flutter_child_ && IsWindow(flutter_child_)) {
    RemoveWindowSubclass(flutter_child_, ChildSubclassProc, kChildSubclassId);
  }
  attached_ = false;
}

void SecondaryWindowChrome::SetClosable(bool closable) {
  if (closable_ == closable) return;
  closable_ = closable;
  if (!closable_ && (hovered_button_ == 3 || pressed_button_ == 3)) {
    UpdateVisualState(0, 0, true);
  }
}

LRESULT CALLBACK SecondaryWindowChrome::TopLevelSubclassProc(
    HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam,
    UINT_PTR subclass_id, DWORD_PTR ref_data) {
  auto* chrome = reinterpret_cast<SecondaryWindowChrome*>(ref_data);
  if (!chrome) return DefSubclassProc(hwnd, message, wparam, lparam);
  const LRESULT result =
      chrome->HandleTopLevelMessage(hwnd, message, wparam, lparam);
  if (message == WM_NCDESTROY) {
    RemoveWindowSubclass(hwnd, TopLevelSubclassProc, subclass_id);
    chrome->window_ = nullptr;
    chrome->attached_ = false;
  }
  return result;
}

LRESULT CALLBACK SecondaryWindowChrome::ChildSubclassProc(
    HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam,
    UINT_PTR subclass_id, DWORD_PTR ref_data) {
  auto* chrome = reinterpret_cast<SecondaryWindowChrome*>(ref_data);
  if (!chrome) return DefSubclassProc(hwnd, message, wparam, lparam);
  const LRESULT result =
      chrome->HandleChildMessage(hwnd, message, wparam, lparam);
  if (message == WM_NCDESTROY) {
    RemoveWindowSubclass(hwnd, ChildSubclassProc, subclass_id);
    chrome->flutter_child_ = nullptr;
  }
  return result;
}

LRESULT SecondaryWindowChrome::HandleTopLevelMessage(
    HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam) {
  if (message == WM_NCHITTEST) {
    return HitTestWindowFrame(hwnd, lparam, closable_);
  }

  const int caption_button = CaptionButtonIdFromHit(wparam);
  switch (message) {
    case WM_NCMOUSEMOVE:
    case WM_NCMOUSEHOVER: {
      TRACKMOUSEEVENT tracking{sizeof(TRACKMOUSEEVENT),
                               TME_NONCLIENT | TME_LEAVE, hwnd, HOVER_DEFAULT};
      TrackMouseEvent(&tracking);
      UpdateVisualState(caption_button, pressed_button_);
      break;
    }
    case WM_NCLBUTTONDOWN:
      if (caption_button != 0 && (caption_button != 3 || closable_)) {
        UpdateVisualState(caption_button, caption_button);
      }
      break;
    case WM_NCLBUTTONUP:
      UpdateVisualState(caption_button, 0);
      break;
    case WM_NCMOUSELEAVE:
      UpdateVisualState(0, 0);
      break;
    case WM_NCRBUTTONUP:
      if (wparam == HTCAPTION) {
        ShowSystemMenu(hwnd, lparam);
        return 0;
      }
      break;
    case WM_SIZE:
      UpdateVisualState(hovered_button_, pressed_button_, true);
      if (lifecycle_callback_) lifecycle_callback_(view_id_, hwnd);
      break;
    case WM_DPICHANGED:
    case WM_ACTIVATE:
    case WM_THEMECHANGED:
    case WM_SETTINGCHANGE:
    case WM_DWMCOLORIZATIONCOLORCHANGED:
    case WM_DWMCOMPOSITIONCHANGED:
      if (lifecycle_callback_) lifecycle_callback_(view_id_, hwnd);
      break;
  }

  LRESULT dwm_result = 0;
  if (DwmDefWindowProc(hwnd, message, wparam, lparam, &dwm_result)) {
    return dwm_result;
  }
  return DefSubclassProc(hwnd, message, wparam, lparam);
}

LRESULT SecondaryWindowChrome::HandleChildMessage(
    HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam) {
  if (message == WM_NCHITTEST && window_ &&
      HitTestWindowFrame(window_, lparam, closable_) != HTCLIENT) {
    return HTTRANSPARENT;
  }
  return DefSubclassProc(hwnd, message, wparam, lparam);
}

void SecondaryWindowChrome::UpdateVisualState(
    int hovered_button, int pressed_button, bool force) {
  if (!closable_) {
    if (hovered_button == 3) hovered_button = 0;
    if (pressed_button == 3) pressed_button = 0;
  }
  const bool maximized = window_ && IsZoomed(window_) != FALSE;
  if (!force && hovered_button_ == hovered_button &&
      pressed_button_ == pressed_button) {
    return;
  }
  hovered_button_ = hovered_button;
  pressed_button_ = pressed_button;
  if (visual_callback_) {
    visual_callback_(
        view_id_, hovered_button_, pressed_button_, maximized, closable_);
  }
}
