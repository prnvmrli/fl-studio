import 'android_system_ui_platform_interface.dart';

class AndroidSystemUi {
  Future<String?> getPlatformVersion() {
    return AndroidSystemUiPlatform.instance.getPlatformVersion();
  }
}
