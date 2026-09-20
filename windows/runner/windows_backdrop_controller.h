#ifndef RUNNER_WINDOWS_BACKDROP_CONTROLLER_H_
#define RUNNER_WINDOWS_BACKDROP_CONTROLLER_H_

#include <windows.h>

#include <string>

struct WindowsBackdropState {
  bool requested = false;
  bool effective = false;
  bool supported = false;
  std::string reason = "disabled";

  bool operator==(const WindowsBackdropState& other) const {
    return requested == other.requested && effective == other.effective &&
           supported == other.supported && reason == other.reason;
  }
  bool operator!=(const WindowsBackdropState& other) const {
    return !(*this == other);
  }
};

// Owns the Windows system-backdrop capability, fallback and persistence policy.
//
// A persisted "enabled" preference is written only after Desktop Acrylic was
// successfully applied. Temporary high-contrast/RDP/composition fallbacks do
// not erase an earlier successful preference, so normal Acrylic can resume
// when the environment becomes capable again.
class WindowsBackdropController {
 public:
  WindowsBackdropController() = default;

  WindowsBackdropState Initialize(HWND hwnd);
  WindowsBackdropState SetRequested(bool enabled);
  WindowsBackdropState Reapply();

  const WindowsBackdropState& state() const { return state_; }

  // Applies the requested policy to another top-level HWND without touching
  // persistence. Used by multiview secondary windows.
  static WindowsBackdropState ApplyToWindow(HWND hwnd, bool requested);

 private:
  static bool LoadRequestedPreference();
  static bool PersistRequestedPreference(bool enabled);

  HWND hwnd_ = nullptr;
  WindowsBackdropState state_;
};

#endif  // RUNNER_WINDOWS_BACKDROP_CONTROLLER_H_
