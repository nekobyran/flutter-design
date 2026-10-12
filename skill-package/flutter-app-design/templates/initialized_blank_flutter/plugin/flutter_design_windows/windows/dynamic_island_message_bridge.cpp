#include "dynamic_island_message_bridge.h"

#include <flutter/standard_method_codec.h>
#include <gdiplus.h>
#include <windowsx.h>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <limits>
#include <stdexcept>
#include <string>

namespace {

constexpr char kChannelName[] = "app.standard/dynamic_island_message";
constexpr wchar_t kOverlayClassName[] =
    L"FLUTTER_DESIGN_DYNAMIC_ISLAND_MESSAGE_OVERLAY";
constexpr float kCompactWidth = 120.0f;
constexpr float kCompactHeight = 27.0f;
constexpr float kMessageWidth = 330.0f;
constexpr float kMessageHeight = 82.0f;
constexpr float kTopOffset = 10.0f;
constexpr float kCanvasPadding = 80.0f;
constexpr float kEnterOffset = 7.0f;
constexpr float kSpringStiffness = 0.10f;
constexpr float kSpringDamping = 0.68f;
constexpr float kReverseMomentumRetention = 0.35f;
constexpr float kRetargetVelocityDistanceRatio = 0.20f;
constexpr auto kDefaultDisplayDuration = std::chrono::milliseconds(5000);
constexpr auto kContentEnterDuration = std::chrono::milliseconds(220);
constexpr auto kContentExitDuration = std::chrono::milliseconds(280);
constexpr UINT_PTR kAnimationTimer = 1;
constexpr UINT kAnimationTimerIntervalMs = 8;

using Clock = std::chrono::steady_clock;

struct SpringValue {
  explicit SpringValue(float initial)
      : value(initial), target(initial), velocity(0.0f) {}

  float value;
  float target;
  float velocity;

  void Retarget(float next_target) {
    if (std::abs(target - next_target) <= std::numeric_limits<float>::epsilon()) {
      return;
    }
    target = next_target;
    const float distance = target - value;
    if (std::abs(distance) <= std::numeric_limits<float>::epsilon()) {
      Snap();
      return;
    }
    float speed = std::abs(velocity);
    if (velocity * distance < 0.0f) {
      speed *= kReverseMomentumRetention;
    }
    velocity = std::min(speed, std::abs(distance) * kRetargetVelocityDistanceRatio);
    if (distance < 0.0f) velocity = -velocity;
  }

  void Tick(float normalized_dt) {
    const float force = (target - value) * kSpringStiffness * normalized_dt;
    velocity = (velocity + force) * std::pow(kSpringDamping, normalized_dt);
    value += velocity * normalized_dt;
    if (!std::isfinite(value) || !std::isfinite(velocity)) {
      Snap();
      return;
    }
    if (IsSettled()) Snap();
  }

  bool IsSettled() const {
    return std::abs(target - value) <= 0.04f && std::abs(velocity) <= 0.004f;
  }

  void Snap() {
    value = target;
    velocity = 0.0f;
  }
};

float EaseOutCubic(float value) {
  const float t = std::clamp(value, 0.0f, 1.0f);
  const float inverse = 1.0f - t;
  return 1.0f - inverse * inverse * inverse;
}

float Progress(Clock::time_point now, Clock::time_point start,
               std::chrono::milliseconds duration) {
  if (start == Clock::time_point{}) return 0.0f;
  const auto elapsed =
      std::chrono::duration_cast<std::chrono::duration<float>>(now - start);
  const float seconds =
      std::chrono::duration_cast<std::chrono::duration<float>>(duration).count();
  return seconds <= 0.0f ? 1.0f : std::clamp(elapsed.count() / seconds, 0.0f, 1.0f);
}

std::wstring Utf16FromUtf8(const std::string& value) {
  if (value.empty()) return std::wstring();
  const int length = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                         value.data(),
                                         static_cast<int>(value.size()), nullptr, 0);
  if (length <= 0) throw std::invalid_argument("Invalid UTF-8 text");
  std::wstring result(static_cast<size_t>(length), L'\0');
  if (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, value.data(),
                          static_cast<int>(value.size()), result.data(), length) !=
      length) {
    throw std::invalid_argument("UTF-8 conversion failed");
  }
  return result;
}

const flutter::EncodableMap& Arguments(
    const flutter::MethodCall<flutter::EncodableValue>& call) {
  const auto* map = std::get_if<flutter::EncodableMap>(call.arguments());
  if (!map) throw std::invalid_argument("Method arguments must be a map");
  return *map;
}

std::string StringArgument(const flutter::EncodableMap& map, const char* key,
                           bool required) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) {
    if (required) throw std::invalid_argument(std::string(key) + " is required");
    return std::string();
  }
  const auto* value = std::get_if<std::string>(&it->second);
  if (!value || (required && value->empty())) {
    throw std::invalid_argument(std::string(key) + " must be a string");
  }
  return *value;
}

int64_t IntArgument(const flutter::EncodableMap& map, const char* key,
                    int64_t fallback) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return fallback;
  if (const auto* value = std::get_if<int32_t>(&it->second)) return *value;
  if (const auto* value = std::get_if<int64_t>(&it->second)) return *value;
  throw std::invalid_argument(std::string(key) + " must be an integer");
}

void AddRoundedRect(Gdiplus::GraphicsPath* path, const Gdiplus::RectF& rect,
                    float radius) {
  const float r = std::clamp(radius, 0.0f,
                             std::min(rect.Width, rect.Height) / 2.0f);
  const float diameter = r * 2.0f;
  if (diameter <= 0.0f) {
    path->AddRectangle(rect);
    return;
  }
  path->AddArc(rect.X, rect.Y, diameter, diameter, 180.0f, 90.0f);
  path->AddArc(rect.GetRight() - diameter, rect.Y, diameter, diameter, 270.0f,
               90.0f);
  path->AddArc(rect.GetRight() - diameter, rect.GetBottom() - diameter,
               diameter, diameter, 0.0f, 90.0f);
  path->AddArc(rect.X, rect.GetBottom() - diameter, diameter, diameter, 90.0f,
               90.0f);
  path->CloseFigure();
}

}  // namespace

class DynamicIslandOverlayWindow {
 public:
  explicit DynamicIslandOverlayWindow(HWND main_window)
      : main_window_(main_window),
        width_(kCompactWidth),
        height_(kCompactHeight),
        radius_(kCompactHeight / 2.0f) {
    Gdiplus::GdiplusStartupInput startup_input;
    if (Gdiplus::GdiplusStartup(&gdiplus_token_, &startup_input, nullptr) !=
        Gdiplus::Ok) {
      throw std::runtime_error("GDI+ startup failed");
    }
    RegisterWindowClass();
    CreateOverlayWindow();
  }

  ~DynamicIslandOverlayWindow() {
    if (window_ && IsWindow(window_)) DestroyWindow(window_);
    window_ = nullptr;
    if (gdiplus_token_ != 0) Gdiplus::GdiplusShutdown(gdiplus_token_);
  }

  void Show(const std::wstring& app_name, const std::wstring& title,
            const std::wstring& detail, std::chrono::milliseconds duration) {
    if (!window_) CreateOverlayWindow();
    app_name_ = app_name.empty() ? L"Luma UI Lab" : app_name;
    title_ = title;
    detail_ = detail;
    const auto now = Clock::now();
    content_enter_started_ = now;
    content_exit_started_ = Clock::time_point{};
    display_until_ = now + duration;
    dismissing_ = false;
    width_.Retarget(kMessageWidth);
    height_.Retarget(kMessageHeight);
    radius_.Retarget(kMessageHeight / 2.0f);
    PositionForMonitor();
        SetWindowPos(window_, HWND_TOPMOST, 0, 0, 0, 0,
                 SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_SHOWWINDOW);
    ShowWindow(window_, SW_SHOWNOACTIVATE);
    last_tick_ = now;
    SetTimer(window_, kAnimationTimer, kAnimationTimerIntervalMs, nullptr);
    Render();
  }

  void Hide() {
    if (!window_ || dismissing_) return;
    dismissing_ = true;
    content_exit_started_ = Clock::now();
    width_.Retarget(kCompactWidth);
    height_.Retarget(kCompactHeight);
    radius_.Retarget(kCompactHeight / 2.0f);
    SetTimer(window_, kAnimationTimer, kAnimationTimerIntervalMs, nullptr);
  }

 private:
  static LRESULT CALLBACK WndProc(HWND hwnd, UINT message, WPARAM wparam,
                                  LPARAM lparam) {
    DynamicIslandOverlayWindow* self = nullptr;
    if (message == WM_NCCREATE) {
      const auto* create = reinterpret_cast<CREATESTRUCTW*>(lparam);
      self = static_cast<DynamicIslandOverlayWindow*>(create->lpCreateParams);
      SetWindowLongPtrW(hwnd, GWLP_USERDATA,
                        reinterpret_cast<LONG_PTR>(self));
      self->window_ = hwnd;
    } else {
      self = reinterpret_cast<DynamicIslandOverlayWindow*>(
          GetWindowLongPtrW(hwnd, GWLP_USERDATA));
    }
    if (self) return self->HandleMessage(message, wparam, lparam);
    return DefWindowProcW(hwnd, message, wparam, lparam);
  }

  LRESULT HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
    switch (message) {
      case WM_TIMER:
        if (wparam == kAnimationTimer) {
          Tick();
          return 0;
        }
        break;
      case WM_NCHITTEST: {
        const POINT screen_point = {GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
        POINT local = screen_point;
        ScreenToClient(window_, &local);
        const auto rect = IslandRectPixels();
        if (PointInsideRoundedRect(static_cast<float>(local.x),
                                   static_cast<float>(local.y), rect,
                                   radius_.value * Scale())) {
          return HTCLIENT;
        }
        return HTTRANSPARENT;
      }
      case WM_MOUSEACTIVATE:
        return MA_NOACTIVATE;
      case WM_LBUTTONUP:
        if (main_window_ && IsWindow(main_window_)) {
          ShowWindow(main_window_, SW_RESTORE);
          SetForegroundWindow(main_window_);
        }
        Hide();
        return 0;
      case WM_ERASEBKGND:
        return 1;
      case WM_DESTROY:
        KillTimer(window_, kAnimationTimer);
        return 0;
    }
    return DefWindowProcW(window_, message, wparam, lparam);
  }

  void RegisterWindowClass() {
    WNDCLASSW existing{};
    if (GetClassInfoW(GetModuleHandleW(nullptr), kOverlayClassName, &existing)) {
      return;
    }
    WNDCLASSW window_class{};
    window_class.hInstance = GetModuleHandleW(nullptr);
    window_class.lpfnWndProc = WndProc;
    window_class.lpszClassName = kOverlayClassName;
    window_class.hCursor = LoadCursor(nullptr, IDC_HAND);
    if (!RegisterClassW(&window_class) && GetLastError() != ERROR_CLASS_ALREADY_EXISTS) {
      throw std::runtime_error("Dynamic Island window class registration failed");
    }
  }

  void CreateOverlayWindow() {
    if (window_ && IsWindow(window_)) return;
    const auto [width, height] = CanvasSizePixels();
    window_ = CreateWindowExW(
        WS_EX_LAYERED | WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_NOACTIVATE,
        kOverlayClassName, L"Luma UI Lab Dynamic Island", WS_POPUP, 0, 0, width,
        height, nullptr, nullptr, GetModuleHandleW(nullptr), this);
    if (!window_) throw std::runtime_error("Dynamic Island overlay creation failed");
  }

  void PositionForMonitor() {
    if (!window_) return;
    const HMONITOR monitor = MonitorFromWindow(
        main_window_ ? main_window_ : window_, MONITOR_DEFAULTTOPRIMARY);
    MONITORINFO info{sizeof(MONITORINFO)};
    if (!GetMonitorInfoW(monitor, &info)) return;
    const auto [width, height] = CanvasSizePixels();
    const int x = info.rcMonitor.left +
                  ((info.rcMonitor.right - info.rcMonitor.left) - width) / 2;
    const int y = info.rcMonitor.top;
    SetWindowPos(window_, HWND_TOPMOST, x, y, width, height,
                 SWP_NOACTIVATE | SWP_SHOWWINDOW);
  }

  void Tick() {
    const auto now = Clock::now();
    if (!dismissing_ && display_until_ != Clock::time_point{} &&
        now >= display_until_) {
      Hide();
    }
    float dt = std::chrono::duration<float>(now - last_tick_).count() * 60.0f;
    last_tick_ = now;
    dt = std::clamp(dt, 0.1f, 6.0f);
    width_.Tick(dt);
    height_.Tick(dt);
    radius_.Tick(dt);
    Render();

    if (dismissing_ && ContentExitProgress(now) <= 0.0f &&
        width_.IsSettled() && height_.IsSettled() && radius_.IsSettled()) {
      KillTimer(window_, kAnimationTimer);
      ShowWindow(window_, SW_HIDE);
    }
  }

  float ContentOpacity(Clock::time_point now) const {
    const float enter = EaseOutCubic(
        Progress(now, content_enter_started_, kContentEnterDuration));
    const float exit = ContentExitProgress(now);
    return std::clamp(enter * exit, 0.0f, 1.0f);
  }

  float ContentExitProgress(Clock::time_point now) const {
    if (content_exit_started_ == Clock::time_point{}) return 1.0f;
    return 1.0f - Progress(now, content_exit_started_, kContentExitDuration);
  }

  float Scale() const {
    if (!main_window_ || !IsWindow(main_window_)) return 1.0f;
    const UINT dpi = GetDpiForWindow(main_window_);
    return dpi > 0 ? static_cast<float>(dpi) / 96.0f : 1.0f;
  }

  std::pair<int, int> CanvasSizePixels() const {
    const float scale = Scale();
    return {static_cast<int>(std::ceil((kMessageWidth + kCanvasPadding) * scale)),
            static_cast<int>(std::ceil((kMessageHeight + kCanvasPadding) * scale))};
  }

  Gdiplus::RectF IslandRectPixels() const {
    const float scale = Scale();
    const auto [canvas_width, canvas_height] = CanvasSizePixels();
    const float width = width_.value * scale;
    const float height = height_.value * scale;
    return Gdiplus::RectF((canvas_width - width) / 2.0f, kTopOffset * scale,
                          width, height);
  }

  static bool PointInsideRoundedRect(float x, float y,
                                     const Gdiplus::RectF& rect,
                                     float radius) {
    if (x < rect.X || x > rect.GetRight() || y < rect.Y ||
        y > rect.GetBottom()) {
      return false;
    }
    const float r = std::clamp(radius, 0.0f,
                               std::min(rect.Width, rect.Height) / 2.0f);
    if (x >= rect.X + r && x <= rect.GetRight() - r) return true;
    if (y >= rect.Y + r && y <= rect.GetBottom() - r) return true;
    const float cx = x < rect.X + r ? rect.X + r : rect.GetRight() - r;
    const float cy = y < rect.Y + r ? rect.Y + r : rect.GetBottom() - r;
    const float dx = x - cx;
    const float dy = y - cy;
    return dx * dx + dy * dy <= r * r;
  }

  void Render() {
    if (!window_ || !IsWindow(window_)) return;
    const auto [canvas_width, canvas_height] = CanvasSizePixels();
    HDC screen_dc = GetDC(nullptr);
    if (!screen_dc) return;
    HDC memory_dc = CreateCompatibleDC(screen_dc);
    if (!memory_dc) {
      ReleaseDC(nullptr, screen_dc);
      return;
    }

    BITMAPINFO bitmap_info{};
    bitmap_info.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    bitmap_info.bmiHeader.biWidth = canvas_width;
    bitmap_info.bmiHeader.biHeight = -canvas_height;
    bitmap_info.bmiHeader.biPlanes = 1;
    bitmap_info.bmiHeader.biBitCount = 32;
    bitmap_info.bmiHeader.biCompression = BI_RGB;
    void* pixels = nullptr;
    HBITMAP bitmap = CreateDIBSection(screen_dc, &bitmap_info, DIB_RGB_COLORS,
                                      &pixels, nullptr, 0);
    if (!bitmap) {
      DeleteDC(memory_dc);
      ReleaseDC(nullptr, screen_dc);
      return;
    }
    const HGDIOBJ old_bitmap = SelectObject(memory_dc, bitmap);

    {
      Gdiplus::Graphics graphics(memory_dc);
      graphics.SetSmoothingMode(Gdiplus::SmoothingModeAntiAlias);
      graphics.SetTextRenderingHint(Gdiplus::TextRenderingHintAntiAliasGridFit);
      graphics.Clear(Gdiplus::Color(0, 0, 0, 0));
      DrawIsland(&graphics);
    }

    RECT window_rect{};
    GetWindowRect(window_, &window_rect);
    POINT destination{window_rect.left, window_rect.top};
    POINT source{0, 0};
    SIZE size{canvas_width, canvas_height};
    BLENDFUNCTION blend{AC_SRC_OVER, 0, 255, AC_SRC_ALPHA};
    UpdateLayeredWindow(window_, screen_dc, &destination, &size, memory_dc,
                        &source, 0, &blend, ULW_ALPHA);

    SelectObject(memory_dc, old_bitmap);
    DeleteObject(bitmap);
    DeleteDC(memory_dc);
    ReleaseDC(nullptr, screen_dc);
  }

  void DrawIsland(Gdiplus::Graphics* graphics) {
    const float scale = Scale();
    const Gdiplus::RectF island = IslandRectPixels();
    Gdiplus::GraphicsPath island_path;
    AddRoundedRect(&island_path, island, radius_.value * scale);

    // Low-cost layered-window shadow. It stays clipped to the transparent
    // app-owned overlay and never introduces an opaque full-window backdrop.
    for (int i = 5; i >= 1; --i) {
      const float inset = static_cast<float>(i) * 1.3f * scale;
      const Gdiplus::RectF shadow(island.X - inset, island.Y - inset * 0.45f,
                                  island.Width + inset * 2.0f,
                                  island.Height + inset * 1.5f);
      Gdiplus::GraphicsPath shadow_path;
      AddRoundedRect(&shadow_path, shadow,
                     radius_.value * scale + inset * 0.6f);
      Gdiplus::SolidBrush shadow_brush(
          Gdiplus::Color(static_cast<BYTE>(7 + i * 2), 0, 0, 0));
      graphics->FillPath(&shadow_brush, &shadow_path);
    }

    Gdiplus::SolidBrush black(Gdiplus::Color(255, 0, 0, 0));
    graphics->FillPath(&black, &island_path);

    const auto now = Clock::now();
    const float opacity = ContentOpacity(now);
    if (opacity <= 0.0f || title_.empty()) return;

    Gdiplus::Region old_clip;
    graphics->GetClip(&old_clip);
    graphics->SetClip(&island_path, Gdiplus::CombineModeIntersect);

    const float final_left =
        (static_cast<float>(CanvasSizePixels().first) - kMessageWidth * scale) /
        2.0f;
    const float enter = EaseOutCubic(
        Progress(now, content_enter_started_, kContentEnterDuration));
    const float offset_y = (1.0f - enter) * kEnterOffset * scale;
    graphics->TranslateTransform(0.0f, offset_y);

    DrawNotificationContent(graphics, final_left, opacity, scale);
    graphics->ResetTransform();
    graphics->SetClip(&old_clip, Gdiplus::CombineModeReplace);
  }

  void DrawNotificationContent(Gdiplus::Graphics* graphics, float final_left,
                               float opacity, float scale) {
    const BYTE alpha = static_cast<BYTE>(std::clamp(opacity, 0.0f, 1.0f) * 255);
    const float icon_size = 42.0f * scale;
    const float icon_left = final_left + 18.0f * scale;
    const float icon_top = kTopOffset * scale +
                           (kMessageHeight * scale - icon_size) / 2.0f;
    Gdiplus::GraphicsPath icon_path;
    AddRoundedRect(&icon_path,
                   Gdiplus::RectF(icon_left, icon_top, icon_size, icon_size),
                   11.0f * scale);
    Gdiplus::SolidBrush icon_background(
        Gdiplus::Color(static_cast<BYTE>(alpha * 0.14f), 255, 255, 255));
    graphics->FillPath(&icon_background, &icon_path);

    Gdiplus::Pen bell_pen(Gdiplus::Color(alpha, 255, 255, 255), 1.7f * scale);
    bell_pen.SetStartCap(Gdiplus::LineCapRound);
    bell_pen.SetEndCap(Gdiplus::LineCapRound);
    const float cx = icon_left + icon_size / 2.0f;
    const float cy = icon_top + icon_size / 2.0f;
    graphics->DrawArc(&bell_pen, cx - 7.0f * scale, cy - 8.0f * scale,
                      14.0f * scale, 14.0f * scale, 200.0f, 140.0f);
    graphics->DrawLine(&bell_pen, cx - 7.0f * scale, cy + 3.0f * scale,
                       cx + 7.0f * scale, cy + 3.0f * scale);
    Gdiplus::SolidBrush bell_dot(Gdiplus::Color(alpha, 255, 255, 255));
    graphics->FillEllipse(&bell_dot, cx - 1.2f * scale, cy + 6.8f * scale,
                          2.4f * scale, 2.4f * scale);

    const float text_left = final_left + 72.0f * scale;
    const float text_right = final_left + kMessageWidth * scale - 18.0f * scale;
    const float text_width = std::max(0.0f, text_right - text_left);
    if (text_width <= 0.0f) return;

    Gdiplus::FontFamily family(L"Segoe UI");
    Gdiplus::Font app_font(&family, 11.0f * scale, Gdiplus::FontStyleRegular,
                           Gdiplus::UnitPixel);
    Gdiplus::Font title_font(&family, 13.0f * scale, Gdiplus::FontStyleBold,
                             Gdiplus::UnitPixel);
    Gdiplus::Font detail_font(&family, 11.0f * scale, Gdiplus::FontStyleRegular,
                              Gdiplus::UnitPixel);
    Gdiplus::StringFormat format(Gdiplus::StringFormat::GenericTypographic());
    format.SetFormatFlags(format.GetFormatFlags() | Gdiplus::StringFormatFlagsNoWrap);
    format.SetTrimming(Gdiplus::StringTrimmingEllipsisCharacter);

    Gdiplus::SolidBrush app_brush(
        Gdiplus::Color(static_cast<BYTE>(alpha * 0.65f), 255, 255, 255));
    Gdiplus::SolidBrush title_brush(Gdiplus::Color(alpha, 255, 255, 255));
    Gdiplus::SolidBrush detail_brush(
        Gdiplus::Color(static_cast<BYTE>(alpha * 0.72f), 255, 255, 255));
    const float top = kTopOffset * scale;
    graphics->DrawString(app_name_.c_str(), -1, &app_font,
                         Gdiplus::RectF(text_left, top + 8.0f * scale,
                                        text_width, 15.0f * scale),
                         &format, &app_brush);
    graphics->DrawString(title_.c_str(), -1, &title_font,
                         Gdiplus::RectF(text_left, top + 26.0f * scale,
                                        text_width, 19.0f * scale),
                         &format, &title_brush);
    if (!detail_.empty()) {
      graphics->DrawString(detail_.c_str(), -1, &detail_font,
                           Gdiplus::RectF(text_left, top + 48.0f * scale,
                                          text_width, 17.0f * scale),
                           &format, &detail_brush);
    }
  }

  HWND main_window_ = nullptr;
  HWND window_ = nullptr;
  ULONG_PTR gdiplus_token_ = 0;
  SpringValue width_;
  SpringValue height_;
  SpringValue radius_;
  std::wstring app_name_;
  std::wstring title_;
  std::wstring detail_;
  Clock::time_point last_tick_ = Clock::now();
  Clock::time_point content_enter_started_{};
  Clock::time_point content_exit_started_{};
  Clock::time_point display_until_{};
  bool dismissing_ = false;
};

DynamicIslandMessageBridge::DynamicIslandMessageBridge(
    flutter::BinaryMessenger* messenger, HWND main_window)
    : overlay_(std::make_unique<DynamicIslandOverlayWindow>(main_window)) {
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, kChannelName, &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        try {
          if (call.method_name() == "isSupported" ||
              call.method_name() == "hasOverlayPermission" ||
              call.method_name() == "requestOverlayPermission") {
            result->Success(flutter::EncodableValue(true));
            return;
          }
          if (call.method_name() == "show") {
            const auto& arguments = Arguments(call);
            const std::wstring app_name =
                Utf16FromUtf8(StringArgument(arguments, "appName", false));
            const std::wstring title =
                Utf16FromUtf8(StringArgument(arguments, "title", true));
            const std::wstring detail =
                Utf16FromUtf8(StringArgument(arguments, "message", false));
            const int64_t duration_ms = std::max<int64_t>(
                400, IntArgument(arguments, "durationMs",
                                 kDefaultDisplayDuration.count()));
            overlay_->Show(app_name, title, detail,
                           std::chrono::milliseconds(duration_ms));
            result->Success();
            return;
          }
          if (call.method_name() == "hide") {
            overlay_->Hide();
            result->Success();
            return;
          }
          result->NotImplemented();
        } catch (const std::invalid_argument& error) {
          result->Error("INVALID_ARGUMENT", error.what());
        } catch (const std::exception& error) {
          result->Error("DYNAMIC_ISLAND_FAILED", error.what());
        }
      });
}

DynamicIslandMessageBridge::~DynamicIslandMessageBridge() = default;
