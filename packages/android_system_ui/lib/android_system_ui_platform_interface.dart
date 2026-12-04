import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'android_system_ui_method_channel.dart';

abstract class AndroidSystemUiPlatform extends PlatformInterface {
  /// Constructs a AndroidSystemUiPlatform.
  AndroidSystemUiPlatform() : super(token: _token);

  static final Object _token = Object();

  static AndroidSystemUiPlatform _instance = MethodChannelAndroidSystemUi();

  /// The default instance of [AndroidSystemUiPlatform] to use.
  ///
  /// Defaults to [MethodChannelAndroidSystemUi].
  static AndroidSystemUiPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [AndroidSystemUiPlatform] when
  /// they register themselves.
  static set instance(AndroidSystemUiPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
