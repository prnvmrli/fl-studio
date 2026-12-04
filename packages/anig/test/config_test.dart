import 'package:anig/anig.dart';
import 'package:anig/src/config.dart';
import 'package:test/test.dart';

void main() {
  group('Config', () {
    test('fills defaults when only image_path is provided', () {
      final config = AnigConfig.parse('''
name: name
anig:
  image_path: assets/logo.png
''');
      expect(config.iconName, 'ic_notification');
      expect(config.outputDirectory, 'android/app/src/main/res');
      expect(config.includeLdpi, false);
    });

    test('No anig section throws exception', () {
      expect(
        () => AnigConfig.parse('''
name: name
'''),
        throwsA(isA<AnigException>()),
      );
    });

    test('Bad icon_name throws exception', () {
      expect(
        () => AnigConfig.parse('''
name: name
anig:
  image_path: assets/logo.png
  icon_name: 123
'''),
        throwsA(isA<AnigException>()),
      );
    });
  });
}
