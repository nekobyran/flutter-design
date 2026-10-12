# Flutter tooling requires CMake 3.14 or later; keep this version so the plugin
# keeps compiling for hosts pinned to older toolchains.
cmake_minimum_required(VERSION 3.14)

set(PROJECT_NAME "flutter_design_windows")
project(${PROJECT_NAME} LANGUAGES CXX)

# This name is used by the generated plugin registrant and must not change.
set(PLUGIN_NAME "flutter_design_windows_plugin")

list(APPEND PLUGIN_SOURCES
  "flutter_design_windows_plugin.cpp"
  "flutter_design_windows_plugin.h"
  "window_chrome_host.cpp"
  "window_chrome_host.h"
  "dynamic_island_message_bridge.cpp"
  "dynamic_island_message_bridge.h"
  "open_with_bridge.cpp"
  "open_with_bridge.h"
  "windows_shell_contract.h"
)

add_library(${PLUGIN_NAME} SHARED
  "include/flutter_design_windows/flutter_design_windows_plugin_c_api.h"
  "flutter_design_windows_plugin_c_api.cpp"
  ${PLUGIN_SOURCES}
)

apply_standard_settings(${PLUGIN_NAME})

set_target_properties(${PLUGIN_NAME} PROPERTIES
  CXX_VISIBILITY_PRESET hidden)
target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL)
target_compile_definitions(${PLUGIN_NAME} PRIVATE NOMINMAX)

target_include_directories(${PLUGIN_NAME} INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_link_libraries(${PLUGIN_NAME} PRIVATE
  flutter
  flutter_wrapper_plugin
  comctl32.lib
  dwmapi.lib
  gdiplus.lib
  ole32.lib
  shell32.lib
  shlwapi.lib
)

set(flutter_design_windows_bundled_libraries
  ""
  PARENT_SCOPE
)
