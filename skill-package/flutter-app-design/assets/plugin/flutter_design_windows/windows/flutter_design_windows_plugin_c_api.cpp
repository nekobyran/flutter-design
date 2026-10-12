#include "include/flutter_design_windows/flutter_design_windows_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "flutter_design_windows_plugin.h"

void FlutterDesignWindowsPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  flutter_design_windows::FlutterDesignWindowsPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
