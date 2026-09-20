#include "windows_backdrop_controller.h"

#include <dwmapi.h>

namespace {

#ifndef DWMWA_SYSTEMBACKDROP_TYPE
#define DWMWA_SYSTEMBACKDROP_TYPE 38
#endif

constexpr int kDwmSystemBackdropNone = 1;
constexpr int kDwmSystemBackdropTransientWindow = 3;
constexpr wchar_t kPreferenceKey[] =
    L"Software\\FlutterDesign\\LumaUILab";
constexpr wchar_t kPreferenceValue[] = L"AcrylicEnabled";

bool IsCompositionEnabled() {
  BOOL enabled = FALSE;
  return SUCCEEDED(DwmIsCompositionEnabled(&enabled)) && enabled != FALSE;
}

bool IsHighContrastEnabled() {
  HIGHCONTRASTW high_contrast{sizeof(HIGHCONTRASTW)};
  if (!SystemParametersInfoW(SPI_GETHIGHCONTRAST, sizeof(high_contrast),
                             &high_contrast, 0)) {
    return false;
  }
  return (high_contrast.dwFlags & HCF_HIGHCONTRASTON) != 0;
}

bool IsRemoteSession() {
  return GetSystemMetrics(SM_REMOTESESSION) != 0;
}

bool SetBackdropType(HWND hwnd, int type) {
  return hwnd != nullptr &&
         SUCCEEDED(DwmSetWindowAttribute(hwnd, DWMWA_SYSTEMBACKDROP_TYPE,
                                         &type, sizeof(type)));
}

WindowsBackdropState EvaluateAndApply(HWND hwnd, bool requested) {
  WindowsBackdropState state;
  state.requested = requested;

  if (!IsCompositionEnabled()) {
    SetBackdropType(hwnd, kDwmSystemBackdropNone);
    state.reason = "composition_unavailable";
    return state;
  }
  if (IsHighContrastEnabled()) {
    SetBackdropType(hwnd, kDwmSystemBackdropNone);
    state.reason = "high_contrast";
    return state;
  }
  if (IsRemoteSession()) {
    SetBackdropType(hwnd, kDwmSystemBackdropNone);
    state.reason = "remote_session";
    return state;
  }

  // Probe the documented Windows 11 backdrop attribute before advertising
  // capability. Unsupported Windows builds fail this call and stay opaque.
  if (!SetBackdropType(hwnd, kDwmSystemBackdropNone)) {
    state.reason = "system_backdrop_unsupported";
    return state;
  }

  state.supported = true;
  if (!requested) {
    state.reason = "disabled";
    return state;
  }

  if (!SetBackdropType(hwnd, kDwmSystemBackdropTransientWindow)) {
    state.supported = false;
    state.reason = "apply_failed";
    return state;
  }

  state.effective = true;
  state.reason = "enabled";
  return state;
}

}  // namespace

WindowsBackdropState WindowsBackdropController::Initialize(HWND hwnd) {
  hwnd_ = hwnd;
  state_ = EvaluateAndApply(hwnd_, LoadRequestedPreference());
  return state_;
}

WindowsBackdropState WindowsBackdropController::SetRequested(bool enabled) {
  if (!hwnd_) return state_;

  if (!enabled) {
    state_ = EvaluateAndApply(hwnd_, false);
    PersistRequestedPreference(false);
    return state_;
  }

  state_ = EvaluateAndApply(hwnd_, true);
  if (state_.effective) {
    PersistRequestedPreference(true);
    return state_;
  }

  // An explicit enable request is not considered enabled until native Acrylic
  // actually succeeds. Do not persist the failed request.
  state_ = EvaluateAndApply(hwnd_, false);
  return state_;
}

WindowsBackdropState WindowsBackdropController::Reapply() {
  if (!hwnd_) return state_;
  state_ = EvaluateAndApply(hwnd_, state_.requested);
  return state_;
}

WindowsBackdropState WindowsBackdropController::ApplyToWindow(
    HWND hwnd, bool requested) {
  return EvaluateAndApply(hwnd, requested);
}

bool WindowsBackdropController::LoadRequestedPreference() {
  DWORD value = 0;
  DWORD size = sizeof(value);
  return RegGetValueW(HKEY_CURRENT_USER, kPreferenceKey, kPreferenceValue,
                      RRF_RT_REG_DWORD, nullptr, &value, &size) ==
             ERROR_SUCCESS &&
         value != 0;
}

bool WindowsBackdropController::PersistRequestedPreference(bool enabled) {
  HKEY key = nullptr;
  if (RegCreateKeyExW(HKEY_CURRENT_USER, kPreferenceKey, 0, nullptr, 0,
                      KEY_SET_VALUE, nullptr, &key, nullptr) != ERROR_SUCCESS) {
    return false;
  }
  const DWORD value = enabled ? 1u : 0u;
  const LONG result = RegSetValueExW(
      key, kPreferenceValue, 0, REG_DWORD,
      reinterpret_cast<const BYTE*>(&value), sizeof(value));
  RegCloseKey(key);
  return result == ERROR_SUCCESS;
}
