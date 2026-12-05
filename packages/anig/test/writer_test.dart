import 'dart:io';
import 'dart:math';

import 'package:anig/src/generator.dart';
import 'package:anig/src/writer.dart';
import 'package:image/image.dart';
import 'package:test/test.dart';

IconSet icons({Rectangle rect = const Rectangle(5, 5, 94, 94)}) {
  final image = encodePng(
    fillRect(
      Image(width: 100, height: 100, numChannels: 4),
      x1: rect.left.toInt(),
      y1: rect.top.toInt(),
      x2: rect.right.toInt(),
      y2: rect.bottom.toInt(),
      color: ColorRgba8(200, 30, 30, 255),
    ),
  );

  return generateIcons(image);
}

void main() {
  group('Writer', () {
    late Directory res;
    setUp(() => res = Directory.systemTemp.createTempSync('anig_writer'));
    tearDown(() => res.deleteSync(recursive: true));

    test('fresh run writes all 5 icons', () {
      final statuses = writeIcons(icons(), resDir: res, iconName: 'test_icon');
      expect(statuses.icons.values, everyElement(WriteStatus.written));
      expect(
        File('${res.path}/drawable-mdpi/test_icon.png').existsSync(),
        isTrue,
      );
    });

    test('second run does not overwrite existing icons', () {
      final statuses1 = writeIcons(icons(), resDir: res, iconName: 'test_icon');
      expect(statuses1.icons.values, everyElement(WriteStatus.written));
      final statuses2 = writeIcons(icons(), resDir: res, iconName: 'test_icon');
      expect(statuses2.icons.values, everyElement(WriteStatus.unchanged));
      expect(statuses2.icons, hasLength(5));
    });

    test('a stray file left alone', () {
      final strayPath = Directory('${res.path}/drawable-mdpi')
        ..createSync(recursive: true);
      final strayFile = File('${strayPath.path}/stray.png')
        ..writeAsStringSync('stray');
      final statuses = writeIcons(icons(), resDir: res, iconName: 'test_icon');
      expect(statuses.icons.values, everyElement(WriteStatus.written));
      expect(strayFile.existsSync(), isTrue);
      expect(strayFile.readAsStringSync(), 'stray');
    });

    test('a different source updates the icons', () {
      final statuses1 = writeIcons(icons(), resDir: res, iconName: 'test_icon');
      expect(statuses1.icons.values, everyElement(WriteStatus.written));
      final newIcons = icons(rect: const Rectangle(5, 5, 90, 40));
      final statuses2 = writeIcons(
        newIcons,
        resDir: res,
        iconName: 'test_icon',
      );
      expect(statuses2.icons.values, everyElement(WriteStatus.updated));
      expect(
        File('${res.path}/drawable-mdpi/test_icon.png').existsSync(),
        isTrue,
      );
    });

    test('fresh run writes keep file', () {
      final statuses = writeIcons(icons(), resDir: res, iconName: 'test_icon');
      expect(statuses.keepFile, WriteStatus.written);
      expect(File('${res.path}/raw/keep_anig.xml').existsSync(), isTrue);
      expect(
        File('${res.path}/raw/keep_anig.xml').readAsStringSync(),
        allOf(
          startsWith('<?xml version="1.0" encoding="utf-8"?>\n<resources '),
          contains('tools:keep="@drawable/test_icon"'),
        ),
      );
    });

    test('second run does not overwrite keep file', () {
      final statuses1 = writeIcons(icons(), resDir: res, iconName: 'test_icon');
      expect(statuses1.keepFile, WriteStatus.written);
      final statuses2 = writeIcons(icons(), resDir: res, iconName: 'test_icon');
      expect(statuses2.keepFile, WriteStatus.unchanged);
      expect(File('${res.path}/raw/keep_anig.xml').existsSync(), isTrue);
      expect(
        File('${res.path}/raw/keep_anig.xml').readAsStringSync(),
        contains('tools:keep="@drawable/test_icon"'),
      );
    });
  });
}
