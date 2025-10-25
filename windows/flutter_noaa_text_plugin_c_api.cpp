#include "include/flutter_noaa_text/flutter_noaa_text_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "flutter_noaa_text_plugin.h"

void FlutterNoaaTextPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  flutter_noaa_text::FlutterNoaaTextPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
