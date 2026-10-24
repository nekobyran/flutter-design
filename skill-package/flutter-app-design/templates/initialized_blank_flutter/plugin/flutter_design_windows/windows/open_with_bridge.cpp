#include "open_with_bridge.h"

#include <flutter/standard_method_codec.h>
#include <shlobj_core.h>
#include <shlwapi.h>
#include <shobjidl_core.h>
#include <windows.h>

#include <filesystem>
#include <set>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace {

constexpr char kChannelName[] = "app.standard/open_with";

std::string Utf8FromUtf16(const wchar_t* utf16_string) {
  if (utf16_string == nullptr) return std::string();
  const int input_length = static_cast<int>(
      wcsnlen(utf16_string, static_cast<size_t>(UNICODE_STRING_MAX_CHARS)));
  const int target_length = ::WideCharToMultiByte(
      CP_UTF8, WC_ERR_INVALID_CHARS, utf16_string, input_length, nullptr, 0,
      nullptr, nullptr);
  if (target_length <= 0) return std::string();
  std::string utf8(static_cast<size_t>(target_length), '\0');
  if (::WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, utf16_string,
                            input_length, utf8.data(), target_length, nullptr,
                            nullptr) != target_length) {
    return std::string();
  }
  return utf8;
}

std::wstring Utf16FromUtf8(const std::string& value) {
  if (value.empty()) return std::wstring();
  const int length = ::MultiByteToWideChar(
      CP_UTF8, MB_ERR_INVALID_CHARS, value.data(), static_cast<int>(value.size()),
      nullptr, 0);
  if (length <= 0) {
    throw std::runtime_error("Invalid UTF-8 value");
  }
  std::wstring result(static_cast<size_t>(length), L'\0');
  const int converted = ::MultiByteToWideChar(
      CP_UTF8, MB_ERR_INVALID_CHARS, value.data(), static_cast<int>(value.size()),
      result.data(), length);
  if (converted != length) {
    throw std::runtime_error("UTF-8 to UTF-16 conversion failed");
  }
  return result;
}

const std::string& RequiredStringArgument(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    const char* key) {
  const auto* arguments =
      std::get_if<flutter::EncodableMap>(call.arguments());
  if (arguments == nullptr) {
    throw std::invalid_argument("Method arguments must be a map");
  }
  const auto iterator = arguments->find(flutter::EncodableValue(key));
  if (iterator == arguments->end()) {
    throw std::invalid_argument(std::string(key) + " is required");
  }
  const auto* value = std::get_if<std::string>(&iterator->second);
  if (value == nullptr || value->empty()) {
    throw std::invalid_argument(std::string(key) + " must be a non-empty string");
  }
  return *value;
}

std::wstring FileExtension(const std::wstring& path) {
  return std::filesystem::path(path).extension().wstring();
}

void RequireExistingFile(const std::wstring& path) {
  const DWORD attributes = ::GetFileAttributesW(path.c_str());
  if (attributes == INVALID_FILE_ATTRIBUTES ||
      (attributes & FILE_ATTRIBUTE_DIRECTORY) != 0) {
    throw std::invalid_argument("File does not exist");
  }
}

struct IconPixels {
  int width = 0;
  int height = 0;
  std::vector<uint8_t> rgba;
};

std::wstring ResolveIconLocation(const std::wstring& icon_location) {
  if (icon_location.rfind(L"@{", 0) != 0) {
    return icon_location;
  }
  wchar_t resolved[32768] = {};
  if (FAILED(::SHLoadIndirectString(icon_location.c_str(), resolved,
                                    ARRAYSIZE(resolved), nullptr))) {
    return icon_location;
  }
  return resolved;
}

bool TryExtractIconPixels(const std::wstring& icon_location, int icon_index,
                          IconPixels* pixels) {
  if (icon_location.empty() || pixels == nullptr) {
    return false;
  }

  constexpr int kIconSize = 48;
  const std::wstring resolved_location = ResolveIconLocation(icon_location);
  HICON large_icon = nullptr;
  HICON small_icon = nullptr;
  const HRESULT extract_hr = ::SHDefExtractIconW(
      resolved_location.c_str(), icon_index, 0, &large_icon, &small_icon,
      MAKELONG(kIconSize, kIconSize));
  if (FAILED(extract_hr) || (large_icon == nullptr && small_icon == nullptr)) {
    if (large_icon != nullptr) ::DestroyIcon(large_icon);
    if (small_icon != nullptr) ::DestroyIcon(small_icon);
    large_icon = nullptr;
    small_icon = nullptr;
    if (::ExtractIconExW(resolved_location.c_str(), icon_index, &large_icon,
                         &small_icon, 1) == 0) {
      if (large_icon != nullptr) ::DestroyIcon(large_icon);
      if (small_icon != nullptr) ::DestroyIcon(small_icon);
      return false;
    }
  }

  HICON icon = large_icon != nullptr ? large_icon : small_icon;
  if (icon == nullptr) {
    if (large_icon != nullptr) ::DestroyIcon(large_icon);
    if (small_icon != nullptr) ::DestroyIcon(small_icon);
    return false;
  }

  BITMAPINFO bitmap_info{};
  bitmap_info.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
  bitmap_info.bmiHeader.biWidth = kIconSize;
  bitmap_info.bmiHeader.biHeight = -kIconSize;
  bitmap_info.bmiHeader.biPlanes = 1;
  bitmap_info.bmiHeader.biBitCount = 32;
  bitmap_info.bmiHeader.biCompression = BI_RGB;

  void* bitmap_bits = nullptr;
  HBITMAP bitmap =
      ::CreateDIBSection(nullptr, &bitmap_info, DIB_RGB_COLORS, &bitmap_bits,
                         nullptr, 0);
  HDC device_context = ::CreateCompatibleDC(nullptr);
  if (bitmap == nullptr || bitmap_bits == nullptr || device_context == nullptr) {
    if (device_context != nullptr) ::DeleteDC(device_context);
    if (bitmap != nullptr) ::DeleteObject(bitmap);
    if (large_icon != nullptr) ::DestroyIcon(large_icon);
    if (small_icon != nullptr) ::DestroyIcon(small_icon);
    return false;
  }

  HGDIOBJ previous_bitmap = ::SelectObject(device_context, bitmap);
  const BOOL drawn =
      ::DrawIconEx(device_context, 0, 0, icon, kIconSize, kIconSize, 0,
                   nullptr, DI_NORMAL);
  ::GdiFlush();

  const auto* source = static_cast<const uint8_t*>(bitmap_bits);
  std::vector<uint8_t> rgba(
      static_cast<size_t>(kIconSize) * static_cast<size_t>(kIconSize) * 4);
  bool has_alpha = false;
  for (size_t index = 0; index < rgba.size(); index += 4) {
    rgba[index] = source[index + 2];
    rgba[index + 1] = source[index + 1];
    rgba[index + 2] = source[index];
    rgba[index + 3] = source[index + 3];
    has_alpha = has_alpha || rgba[index + 3] != 0;
  }
  if (!has_alpha) {
    for (size_t index = 3; index < rgba.size(); index += 4) {
      rgba[index] = 255;
    }
  }

  if (previous_bitmap != nullptr) {
    ::SelectObject(device_context, previous_bitmap);
  }
  ::DeleteDC(device_context);
  ::DeleteObject(bitmap);
  if (large_icon != nullptr) ::DestroyIcon(large_icon);
  if (small_icon != nullptr) ::DestroyIcon(small_icon);

  if (!drawn) {
    return false;
  }
  pixels->width = kIconSize;
  pixels->height = kIconSize;
  pixels->rgba = std::move(rgba);
  return true;
}

flutter::EncodableMap PlatformIconMessage(const IconPixels& icon) {
  return flutter::EncodableMap{
      {flutter::EncodableValue("width"), flutter::EncodableValue(icon.width)},
      {flutter::EncodableValue("height"), flutter::EncodableValue(icon.height)},
      {flutter::EncodableValue("rgba"), flutter::EncodableValue(icon.rgba)},
  };
}

flutter::EncodableList QueryHandlers(const std::wstring& path) {
  RequireExistingFile(path);
  const std::wstring extension = FileExtension(path);
  if (extension.empty()) {
    throw std::invalid_argument(
        "Windows open-with enumeration requires a file extension");
  }

  IEnumAssocHandlers* enumerator = nullptr;
  HRESULT hr = ::SHAssocEnumHandlers(extension.c_str(), ASSOC_FILTER_NONE,
                                     &enumerator);
  if (FAILED(hr) || enumerator == nullptr) {
    throw std::runtime_error("SHAssocEnumHandlers failed");
  }

  flutter::EncodableList result;
  std::set<std::wstring> seen_ids;
  IAssocHandler* handler = nullptr;
  ULONG fetched = 0;
  while (enumerator->Next(1, &handler, &fetched) == S_OK) {
    LPWSTR raw_name = nullptr;
    LPWSTR raw_ui_name = nullptr;
    LPWSTR raw_icon_location = nullptr;
    int icon_index = 0;
    const HRESULT name_hr = handler->GetName(&raw_name);
    const HRESULT ui_name_hr = handler->GetUIName(&raw_ui_name);
    const HRESULT icon_hr =
        handler->GetIconLocation(&raw_icon_location, &icon_index);

    if (SUCCEEDED(name_hr) && raw_name != nullptr && raw_name[0] != L'\0') {
      const std::wstring id(raw_name);
      if (seen_ids.insert(id).second) {
        std::wstring label = id;
        if (SUCCEEDED(ui_name_hr) && raw_ui_name != nullptr &&
            raw_ui_name[0] != L'\0') {
          label.assign(raw_ui_name);
        }
        flutter::EncodableMap entry{
            {flutter::EncodableValue("id"),
             flutter::EncodableValue(Utf8FromUtf16(id.c_str()))},
            {flutter::EncodableValue("label"),
             flutter::EncodableValue(Utf8FromUtf16(label.c_str()))},
        };
        if (SUCCEEDED(icon_hr) && raw_icon_location != nullptr &&
            raw_icon_location[0] != L'\0') {
          IconPixels icon;
          if (TryExtractIconPixels(raw_icon_location, icon_index, &icon)) {
            entry.emplace(flutter::EncodableValue("icon"),
                          flutter::EncodableValue(PlatformIconMessage(icon)));
          }
        }
        result.emplace_back(std::move(entry));
      }
    }

    if (raw_name != nullptr) ::CoTaskMemFree(raw_name);
    if (raw_ui_name != nullptr) ::CoTaskMemFree(raw_ui_name);
    if (raw_icon_location != nullptr) ::CoTaskMemFree(raw_icon_location);
    handler->Release();
    handler = nullptr;
    fetched = 0;
  }

  enumerator->Release();
  return result;
}

IDataObject* CreateFileDataObject(const std::wstring& path) {
  PIDLIST_ABSOLUTE absolute = nullptr;
  HRESULT hr = ::SHParseDisplayName(path.c_str(), nullptr, &absolute, 0, nullptr);
  if (FAILED(hr) || absolute == nullptr) {
    throw std::runtime_error("SHParseDisplayName failed");
  }

  PIDLIST_ABSOLUTE parent = ::ILClone(absolute);
  if (parent == nullptr || !::ILRemoveLastID(parent)) {
    if (parent != nullptr) ::ILFree(parent);
    ::ILFree(absolute);
    throw std::runtime_error("Failed to split shell item path");
  }

  PCUITEMID_CHILD child = ::ILFindLastID(absolute);
  PCUITEMID_CHILD children[] = {child};

  IDataObject* data_object = nullptr;
  hr = ::SHCreateDataObject(parent, 1, children, nullptr, IID_PPV_ARGS(&data_object));

  ::ILFree(parent);
  ::ILFree(absolute);

  if (FAILED(hr) || data_object == nullptr) {
    throw std::runtime_error("SHCreateDataObject failed");
  }
  return data_object;
}

void OpenWithHandler(const std::wstring& path, const std::wstring& handler_id) {
  RequireExistingFile(path);
  const std::wstring extension = FileExtension(path);
  if (extension.empty()) {
    throw std::invalid_argument(
        "Windows open-with invocation requires a file extension");
  }

  IEnumAssocHandlers* enumerator = nullptr;
  HRESULT hr = ::SHAssocEnumHandlers(extension.c_str(), ASSOC_FILTER_NONE,
                                     &enumerator);
  if (FAILED(hr) || enumerator == nullptr) {
    throw std::runtime_error("SHAssocEnumHandlers failed");
  }

  IDataObject* data_object = nullptr;
  IAssocHandler* handler = nullptr;
  ULONG fetched = 0;
  bool matched = false;
  HRESULT invoke_hr = E_FAIL;

  while (enumerator->Next(1, &handler, &fetched) == S_OK) {
    LPWSTR raw_name = nullptr;
    const HRESULT name_hr = handler->GetName(&raw_name);
    if (SUCCEEDED(name_hr) && raw_name != nullptr && handler_id == raw_name) {
      matched = true;
      data_object = CreateFileDataObject(path);
      invoke_hr = handler->Invoke(data_object);
      data_object->Release();
      data_object = nullptr;
    }
    if (raw_name != nullptr) ::CoTaskMemFree(raw_name);
    handler->Release();
    handler = nullptr;
    fetched = 0;
    if (matched) break;
  }

  enumerator->Release();

  if (!matched) {
    throw std::invalid_argument("Selected Windows handler is no longer available");
  }
  if (FAILED(invoke_hr)) {
    throw std::runtime_error("IAssocHandler::Invoke failed");
  }
}

}  // namespace

OpenWithBridge::OpenWithBridge(flutter::BinaryMessenger* messenger) {
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, kChannelName, &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        try {
          if (call.method_name() == "queryHandlers") {
            const std::wstring path = Utf16FromUtf8(RequiredStringArgument(call, "path"));
            result->Success(flutter::EncodableValue(QueryHandlers(path)));
            return;
          }
          if (call.method_name() == "openWith") {
            const std::wstring path = Utf16FromUtf8(RequiredStringArgument(call, "path"));
            const std::wstring handler_id =
                Utf16FromUtf8(RequiredStringArgument(call, "handlerId"));
            OpenWithHandler(path, handler_id);
            result->Success();
            return;
          }
          result->NotImplemented();
        } catch (const std::invalid_argument& error) {
          result->Error("INVALID_ARGUMENT", error.what());
        } catch (const std::exception& error) {
          result->Error("OPEN_WITH_FAILED", error.what());
        }
      });
}

OpenWithBridge::~OpenWithBridge() = default;
