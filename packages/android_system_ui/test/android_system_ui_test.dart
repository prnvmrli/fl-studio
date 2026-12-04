import 'package:flutter_test/flutter_test.dart';
import 'package:android_system_ui/android_system_ui.dart';
import 'package:android_system_ui/android_system_ui_platform_interface.dart';
import 'package:android_system_ui/android_system_ui_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockAndroidSystemUiPlatform
    with MockPlatformInterfaceMixin
    implements AndroidSystemUiPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final AndroidSystemUiPlatform initialPlatform =
      AndroidSystemUiPlatform.instance;

  test('$MethodChannelAndroidSystemUi is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelAndroidSystemUi>());
  });

  test('getPlatformVersion', () async {
    AndroidSystemUi androidSystemUiPlugin = AndroidSystemUi();
    MockAndroidSystemUiPlatform fakePlatform = MockAndroidSystemUiPlatform();
    AndroidSystemUiPlatform.instance = fakePlatform;

    expect(await androidSystemUiPlugin.getPlatformVersion(), '42');
  });
}
