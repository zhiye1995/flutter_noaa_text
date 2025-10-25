import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'flutter_noaa_text_method_channel.dart';

abstract class FlutterNoaaTextPlatform extends PlatformInterface {
  /// Constructs a FlutterNoaaTextPlatform.
  FlutterNoaaTextPlatform() : super(token: _token);

  static final Object _token = Object();

  static FlutterNoaaTextPlatform _instance = MethodChannelFlutterNoaaText();

  /// The default instance of [FlutterNoaaTextPlatform] to use.
  ///
  /// Defaults to [MethodChannelFlutterNoaaText].
  static FlutterNoaaTextPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [FlutterNoaaTextPlatform] when
  /// they register themselves.
  static set instance(FlutterNoaaTextPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
