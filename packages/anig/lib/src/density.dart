/// Output densities for a 24 dp notification small icon.
///
/// This is `anig`'s convention for a density-scaled resource set, not an
/// Android requirement for these exact files.
enum Density {
  ldpi(18),
  mdpi(24),
  hdpi(36),
  xhdpi(48),
  xxhdpi(72),
  xxxhdpi(96);

  const Density(this.size);

  /// Width and height of the generated PNG, in pixels.
  final int size;

  /// Android resource directory, e.g. `drawable-xhdpi`.
  String get directory => 'drawable-$name';
}
