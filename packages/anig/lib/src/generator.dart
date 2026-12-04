import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'density.dart';

/// Thrown when the source artwork cannot produce a notification icon.
class AnigException implements Exception {
  AnigException(this.message);

  final String message;

  @override
  String toString() => 'anig: $message';
}

/// Generated PNG bytes per density, plus non-fatal warnings about the source.
typedef IconSet = ({Map<Density, Uint8List> pngs, List<String> warnings});

/// Artwork is fitted into 22 dp of the 24 dp canvas.
const _opticalRatio = 22 / 24;

/// Converts [sourcePng] into white, alpha-preserving icons for each density.
///
/// LDPI is skipped unless [includeLdpi] is true. Throws [AnigException] when
/// the bytes are not a PNG or contain no visible pixels.
IconSet generateIcons(Uint8List sourcePng, {bool includeLdpi = false}) {
  final source = img.PngDecoder().decode(sourcePng);
  if (source == null) {
    throw AnigException('source is not a valid PNG image.');
  }
  final rgba = source.convert(numChannels: 4, format: img.Format.uint8);

  final warnings = <String>[];
  var minAlpha = 255;
  var maxAlpha = 0;
  for (final p in rgba) {
    final a = p.a.toInt();
    if (a < minAlpha) minAlpha = a;
    if (a > maxAlpha) maxAlpha = a;
  }
  if (maxAlpha == 0) {
    throw AnigException('source is fully transparent; it has no artwork.');
  }
  if (minAlpha == 255) {
    warnings.add(
      'source has no transparency; the whole image will render as a solid '
      'white square.',
    );
  }

  final artwork = trimToArtwork(whiteSilhouette(rgba));
  final area = (Density.xxxhdpi.size * _opticalRatio).round();
  final longest = max(artwork.width, artwork.height);
  if (longest < area) {
    warnings.add(
      'artwork is only $longest px; it will be upscaled to $area px and may '
      'look blurry at xxxhdpi.',
    );
  }

  final pngs = {
    for (final d in Density.values)
      if (includeLdpi || d != Density.ldpi)
        d: img.encodePng(fitToCanvas(artwork, d.size)),
  };
  return (pngs: pngs, warnings: warnings);
}

/// Sets every pixel's RGB to white, leaving alpha untouched.
img.Image whiteSilhouette(img.Image rgba) {
  final out = rgba.clone();
  for (final p in out) {
    p
      ..r = 255
      ..g = 255
      ..b = 255;
  }
  return out;
}

/// Crops fully transparent margins. [rgba] must contain a visible pixel.
img.Image trimToArtwork(img.Image rgba) {
  final [x, y, w, h] = img.findTrim(rgba, mode: img.TrimMode.transparent);
  return img.copyCrop(rgba, x: x, y: y, width: w, height: h);
}

/// Scales [artwork] to fit the optical area of a [size] x [size] canvas,
/// preserving aspect ratio, and centres it on a transparent background.
img.Image fitToCanvas(img.Image artwork, int size) {
  final area = (size * _opticalRatio).round();
  final scale =
      area / (artwork.width > artwork.height ? artwork.width : artwork.height);
  final w = (artwork.width * scale).round().clamp(1, area);
  final h = (artwork.height * scale).round().clamp(1, area);
  final resized = img.copyResize(
    artwork,
    width: w,
    height: h,
    interpolation: scale < 1
        ? img.Interpolation.average
        : img.Interpolation.linear,
  );
  final canvas = img.Image(width: size, height: size, numChannels: 4);
  return img.compositeImage(
    canvas,
    resized,
    dstX: (size - w) ~/ 2,
    dstY: (size - h) ~/ 2,
    blend: img.BlendMode.direct,
  );
}
