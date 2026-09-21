#ifndef RUNNER_SECONDARY_WINDOW_CHROME_H_
#define RUNNER_SECONDARY_WINDOW_CHROME_H_

#include <windows.h>

#include <cstdint>
#include <functional>

class SecondaryWindowChrome {
 public:
  using VisualCallback =
      std::function<void(int64_t view_id, int hovered_button,
                         int pressed_button, bool maximized, bool closable)>;
  using LifecycleCallback =
      std::function<void(int64_t view_id, HWND window)>;

  SecondaryWindowChrome(int64_t view_id, HWND window, HWND flutter_child,
                        VisualCallback visual_callback,
                        LifecycleCallback lifecycle_callback);
  ~SecondaryWindowChrome();

  bool Attach();
  void Detach();
  void SetClosable(bool closable);
  bool attached() const { return attached_; }

 private:
  static LRESULT CALLBACK TopLevelSubclassProc(
      HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam,
      UINT_PTR subclass_id, DWORD_PTR ref_data);
  static LRESULT CALLBACK ChildSubclassProc(
      HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam,
      UINT_PTR subclass_id, DWORD_PTR ref_data);

  LRESULT HandleTopLevelMessage(HWND hwnd, UINT message, WPARAM wparam,
                                LPARAM lparam);
  LRESULT HandleChildMessage(HWND hwnd, UINT message, WPARAM wparam,
                             LPARAM lparam);
  void UpdateVisualState(int hovered_button, int pressed_button,
                         bool force = false);

  int64_t view_id_;
  HWND window_;
  HWND flutter_child_;
  VisualCallback visual_callback_;
  LifecycleCallback lifecycle_callback_;
  bool attached_ = false;
  bool closable_ = true;
  int hovered_button_ = 0;
  int pressed_button_ = 0;
};

#endif  // RUNNER_SECONDARY_WINDOW_CHROME_H_
