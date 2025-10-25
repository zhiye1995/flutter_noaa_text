import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_noaa_text/flutter_noaa_text.dart';
import 'package:flutter_noaa_text/flutter_noaa_text_platform_interface.dart';
import 'package:flutter_noaa_text/flutter_noaa_text_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockFlutterNoaaTextPlatform
    with MockPlatformInterfaceMixin
    implements FlutterNoaaTextPlatform {

  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final FlutterNoaaTextPlatform initialPlatform = FlutterNoaaTextPlatform.instance;

  test('$MethodChannelFlutterNoaaText is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelFlutterNoaaText>());
  });

  test('getPlatformVersion', () async {
    FlutterNoaaText flutterNoaaTextPlugin = FlutterNoaaText();
    MockFlutterNoaaTextPlatform fakePlatform = MockFlutterNoaaTextPlatform();
    FlutterNoaaTextPlatform.instance = fakePlatform;

    expect(await flutterNoaaTextPlugin.getPlatformVersion(), '42');
  });
}
