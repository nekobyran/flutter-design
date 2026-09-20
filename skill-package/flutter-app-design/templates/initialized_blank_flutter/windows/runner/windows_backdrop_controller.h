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

class WindowsBackdropController {
 public:
  WindowsBackdropController() = default;

  WindowsBackdropState Initialize(HWND hwnd);
  WindowsBackdropState SetRequested(bool enabled);
  WindowsBackdropState Reapply();

  const WindowsBackdropState& state() const { return state_; }

 private:
  static bool LoadRequestedPreference();
  static bool PersistRequestedPreference(bool enabled);

  HWND hwnd_ = nullptr;
  WindowsBackdropState state_;
};

#endif  // RUNNER_WINDOWS_BACKDROP_CONTROLLER_H_
