import 'dart:typed_data';

import 'package:anig/anig.dart';
import 'package:anig/src/generator.dart';
import 'package:image/image.dart' as img;
import 'package:test/test.dart';

/// A transparent [w]x[h] PNG with a solid red rectangle at [x],[y] of [rw]x[rh].
Uint8List png(int w, int h, {int x = 0, int y = 0, int? rw, int? rh}) {
  final image = img.Image(width: w, height: h, numChannels: 4);
  img.fillRect(
    image,
    x1: x,
    y1: y,
    x2: x + (rw ?? w) - 1,
    y2: y + (rh ?? h) - 1,
    color: img.ColorRgba8(200, 30, 30, 255),
  );
  return img.encodePng(image);
}

/// Bounding box of visible pixels as [x, y, width, height].
List<int> bounds(Uint8List bytes) =>
    img.findTrim(img.decodePng(bytes)!, mode: img.TrimMode.transparent);

void main() {
  test('rejects bytes that are not a PNG', () {
    expect(
      () => generateIcons(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<AnigException>()),
    );
  });

  test('rejects fully transparent artwork', () {
    expect(
      () => generateIcons(
        img.encodePng(img.Image(width: 32, height: 32, numChannels: 4)),
      ),
      throwsA(isA<AnigException>()),
    );
  });

  test('warns, but still generates, for fully opaque artwork', () {
    final result = generateIcons(png(100, 100));
    expect(result.warnings, hasLength(1));
    expect(result.pngs, hasLength(5));
  });

  test('warns when artwork is smaller than the xxxhdpi area', () {
    // 100×100 canvas, 40×40 logo in the middle, transparent around it.
    final result = generateIcons(png(100, 100, x: 30, y: 30, rw: 40, rh: 40));
    expect(result.warnings, hasLength(1));
    expect(result.pngs, hasLength(5));
  });

  test('outputs exact sizes for five densities, ldpi only on request', () {
    final source = png(100, 100, x: 10, y: 10, rw: 90, rh: 90);
    final standard = generateIcons(source);
    expect(standard.warnings, isEmpty);
    expect(standard.pngs.keys, isNot(contains(Density.ldpi)));
    expect(generateIcons(source, includeLdpi: true).pngs, hasLength(6));
    for (final MapEntry(key: d, value: bytes) in standard.pngs.entries) {
      final out = img.decodePng(bytes)!;
      expect([out.width, out.height], [d.size, d.size], reason: d.name);
    }
  });

  test('white silhouette keeps source alpha, including antialiased edges', () {
    final source = img.Image(width: 2, height: 1, numChannels: 4)
      ..setPixelRgba(0, 0, 255, 0, 0, 128)
      ..setPixelRgba(1, 0, 0, 0, 255, 0);
    final out = whiteSilhouette(source);
    expect(out.getPixel(0, 0).toList(), [255, 255, 255, 128]);
    expect(out.getPixel(1, 0).a, 0);
  });

  test('every visible output pixel is white', () {
    final pngs = generateIcons(png(64, 40, x: 5, y: 5, rw: 50, rh: 30)).pngs;
    for (final bytes in pngs.values) {
      for (final p in img.decodePng(bytes)!) {
        if (p.a > 0) expect([p.r, p.g, p.b], [255, 255, 255]);
      }
    }
  });

  group('fits and centres within the 22/24 optical area', () {
    final cases = {
      'square': png(50, 50),
      'wide': png(200, 50, x: 0, y: 0, rw: 200, rh: 50),
      'tall': png(30, 120),
      'transparent margins': png(300, 300, x: 250, y: 0, rw: 40, rh: 40),
      'tiny (upscaled)': png(4, 4, x: 1, y: 1, rw: 2, rh: 2),
    };
    for (final MapEntry(key: name, value: source) in cases.entries) {
      test(name, () {
        final xxxhdpi = generateIcons(source).pngs[Density.xxxhdpi]!;
        final [x, y, w, h] = bounds(xxxhdpi);
        // 96 px canvas -> 88 px artwork area -> 4 px padding each side.
        expect(w > h ? w : h, 88);
        expect(x + w / 2, closeTo(48, 1));
        expect(y + h / 2, closeTo(48, 1));
      });
    }

    test('aspect ratio is preserved', () {
      final [_, _, w, h] = bounds(
        generateIcons(cases['wide']!).pngs[Density.xxxhdpi]!,
      );
      expect(w / h, closeTo(4, 0.1));
    });
  });

  test('repeated runs are byte-identical', () {
    final source = png(77, 51, x: 3, y: 9, rw: 60, rh: 33);
    final a = generateIcons(source).pngs;
    final b = generateIcons(source).pngs;
    for (final d in a.keys) {
      expect(a[d], b[d], reason: d.name);
    }
  });
}
