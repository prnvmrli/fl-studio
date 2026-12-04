import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'android_system_ui_platform_interface.dart';

/// An implementation of [AndroidSystemUiPlatform] that uses method channels.
class MethodChannelAndroidSystemUi extends AndroidSystemUiPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('android_system_ui');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
