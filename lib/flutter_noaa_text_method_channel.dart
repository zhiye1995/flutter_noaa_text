import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'flutter_noaa_text_platform_interface.dart';

/// An implementation of [FlutterNoaaTextPlatform] that uses method channels.
class MethodChannelFlutterNoaaText extends FlutterNoaaTextPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('flutter_noaa_text');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }
}
