#include "flutter_design_windows_plugin.h"

#include <optional>

#include "dynamic_island_message_bridge.h"
#include "open_with_bridge.h"

namespace flutter_design_windows {

namespace {

constexpr char kChromeChannel[] = "app/windows_chrome";

}  // namespace

void FlutterDesignWindowsPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  auto plugin = std::make_unique<FlutterDesignWindowsPlugin>(registrar);
  registrar->AddPlugin(std::move(plugin));
}

FlutterDesignWindowsPlugin::FlutterDesignWindowsPlugin(
    flutter::PluginRegistrarWindows* registrar)
    : registrar_(registrar) {
  chrome_ = std::make_unique<WindowChromeHost>(registrar->messenger());

  // The host runner creates and owns the top-level window. The delegate is the
  // supported way for a plugin to observe it; the first message is enough to
  // adopt the handle before the runner shows the window.
  window_proc_delegate_id_ = registrar_->RegisterTopLevelWindowProcDelegate(
      [this](HWND hwnd, UINT, WPARAM, LPARAM)
          -> std::optional<LRESULT> {
        if (!chrome_->attached()) {
          chrome_->AttachTo(hwnd);
        }
        return std::nullopt;
      });

  HWND view_window = registrar_->GetView() == nullptr
                         ? nullptr
                         : registrar_->GetView()->GetNativeWindow();
  if (view_window != nullptr) {
    chrome_->AttachChild(view_window);
  }

  chrome_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar_->messenger(), kChromeChannel,
          &flutter::StandardMethodCodec::GetInstance());
  chrome_channel_->SetMethodCallHandler(
      [this](const auto& call, auto result) {
        HandleChromeCall(call, std::move(result));
      });

  open_with_ = std::make_unique<OpenWithBridge>(registrar_->messenger());
  HWND root =
      view_window == nullptr ? nullptr : GetAncestor(view_window, GA_ROOT);
  dynamic_island_ = std::make_unique<DynamicIslandMessageBridge>(
      registrar_->messenger(), root == nullptr ? view_window : root);
}

FlutterDesignWindowsPlugin::~FlutterDesignWindowsPlugin() {
  chrome_channel_ = nullptr;
  dynamic_island_ = nullptr;
  open_with_ = nullptr;
  if (window_proc_delegate_id_ >= 0) {
    registrar_->UnregisterTopLevelWindowProcDelegate(
        window_proc_delegate_id_);
    window_proc_delegate_id_ = -1;
  }
  chrome_ = nullptr;
}

void FlutterDesignWindowsPlugin::HandleChromeCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (call.method_name() != "initialize") {
    result->NotImplemented();
    return;
  }
  // Resolving through the Flutter view is only valid once the runner has
  // parented it, which is exactly when Dart calls initialize on its first
  // build. The delegate path above normally wins the race.
  HWND view = registrar_->GetView()->GetNativeWindow();
  HWND root = view == nullptr ? nullptr : GetAncestor(view, GA_ROOT);
  if (root == nullptr || root == view) {
    result->Error("WINDOW_NOT_READY",
                  "The Flutter view is not parented to a top-level window.");
    return;
  }
  chrome_->AttachTo(root);
  result->Success(flutter::EncodableValue(true));
}

}  // namespace flutter_design_windows
