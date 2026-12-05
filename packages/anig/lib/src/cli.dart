import 'dart:io';

import 'package:anig/anig.dart';
import 'package:anig/src/config.dart';
import 'package:anig/src/version.dart';
import 'package:anig/src/writer.dart';
import 'package:image/image.dart' as img;

const _help = '''
Generate Android notification small icons from one transparent PNG.

Usage: dart run anig [options]

Options:
  -h, --help       Show this help.
  -v, --version    Print the anig version.
      --check      Write nothing. Exit 1 if any generated file is missing or
                   out of date (for CI).
      --dry-run    Write nothing. Show what a real run would change.
      --validate   Check the config and source image only. Write nothing.
      --verbose    Also print the resolved config, paths and file sizes.

Configuration (pubspec.yaml):
  anig:
    image_path: assets/notification.png         # required
    icon_name: ic_notification                  # default
    output_directory: android/app/src/main/res  # default
    include_ldpi: false                         # default

Exit codes:
  0   success
  1   --check found missing or out-of-date files
  64  invalid arguments
  65  unusable image (not a PNG, or fully transparent)
  78  configuration error''';

int runCli(
  List<String> args, {
  Directory? projectDir,
  StringSink? out,
  StringSink? err,
}) {
  final dir = projectDir ?? Directory.current;
  final o = out ?? stdout;
  final e = err ?? stderr;
  // Colour only on a real terminal, and never when NO_COLOR is set.
  final ansi =
      out == null &&
      stdout.supportsAnsiEscapes &&
      !Platform.environment.containsKey('NO_COLOR');
  String paint(String code, String s) => ansi ? '\x1B[${code}m$s\x1B[0m' : s;

  int fail(int code, String message) {
    e.writeln('${paint('31', 'error:')} $message');
    return code;
  }

  if (args case ['--help' || '-h']) {
    o.writeln(_help);
    return 0;
  }
  if (args case ['--version' || '-v']) {
    o.writeln('anig $anigVersion');
    return 0;
  }
  const modes = {'--check', '--dry-run', '--validate'};
  for (final a in args) {
    if (!modes.contains(a) && a != '--verbose') {
      return fail(
        64,
        'unexpected argument "$a".\n'
        'Run "dart run anig --help" for usage.',
      );
    }
  }
  final chosen = args.where(modes.contains).toSet();
  if (chosen.length > 1) {
    return fail(64, 'use only one of ${modes.join(', ')}.');
  }
  final mode = chosen.firstOrNull;
  final verbose = args.contains('--verbose');

  final pubspec = File('${dir.path}/pubspec.yaml');
  if (!pubspec.existsSync()) {
    return fail(
      78,
      'no pubspec.yaml in ${dir.path}. Run anig from your app root.',
    );
  }

  final AnigConfig config;
  try {
    config = AnigConfig.parse(pubspec.readAsStringSync());
  } on AnigException catch (ex) {
    return fail(78, ex.message);
  }

  final image = File('${dir.path}/${config.imagePath}');
  if (!image.existsSync()) {
    return fail(78, 'image_path "${config.imagePath}" does not exist.');
  }
  final resDir = Directory('${dir.path}/${config.outputDirectory}');
  if (!resDir.existsSync()) {
    return fail(
      78,
      'output_directory "${config.outputDirectory}" does not exist.',
    );
  }

  final source = image.readAsBytesSync();
  if (verbose) {
    final info = img.PngDecoder().startDecode(source);
    o
      ..writeln('config')
      ..writeln('  image_path        ${image.absolute.path}')
      ..writeln(
        '                    '
        '${info == null ? 'not a PNG' : '${info.width}×${info.height} px'}, '
        '${source.length} B',
      )
      ..writeln('  icon_name         ${config.iconName}')
      ..writeln('  output_directory  ${resDir.absolute.path}')
      ..writeln('  include_ldpi      ${config.includeLdpi}\n');
  }

  final IconSet icons;
  try {
    icons = generateIcons(source, includeLdpi: config.includeLdpi);
  } on AnigException catch (ex) {
    return fail(65, ex.message);
  }

  for (final w in icons.warnings) {
    e.writeln('${paint('33', 'warning:')} $w');
  }

  if (mode == '--validate') {
    o.writeln(
      '${paint('32', '✓')} config and ${config.imagePath} are valid '
      '(${icons.pngs.length + 1} files would be generated)',
    );
    return 0;
  }

  final dryRun = mode != null;
  final result = writeIcons(
    icons,
    resDir: resDir,
    iconName: config.iconName,
    dryRun: dryRun,
  );

  o.writeln(
    '${config.imagePath} → ${config.outputDirectory}'
    '${dryRun ? ' (dry run, nothing written)' : ''}\n',
  );
  void row(WriteStatus status, String path, [String size = '', int? bytes]) {
    final label = status.name.padRight(9);
    final colored = status == WriteStatus.unchanged
        ? paint('2', label)
        : paint('32', label);
    final extra = verbose && bytes != null ? '  $bytes B' : '';
    o.writeln(
      '  $colored  ${path.padRight(38)}${size.padRight(5)}$extra'.trimRight(),
    );
  }

  for (final MapEntry(key: density, value: status) in result.icons.entries) {
    row(
      status,
      '${density.directory}/${config.iconName}.png',
      '${density.size}×${density.size}',
      icons.pngs[density]!.length,
    );
  }
  row(result.keepFile, 'raw/keep_anig.xml');

  final all = [...result.icons.values, result.keepFile];
  final counts = [
    for (final s in WriteStatus.values)
      if (all.where((x) => x == s).length case final n when n > 0)
        '$n ${s.name}',
  ];
  final stale = all.any((s) => s != WriteStatus.unchanged);
  if (mode == '--check') {
    if (stale) {
      e.writeln(
        '${paint('31', 'error:')} generated files are missing or out of '
        'date. Run "dart run anig" and commit the result.',
      );
      return 1;
    }
    o.writeln('\n${paint('32', '✓')} ${all.length} files up to date');
    return 0;
  }
  o.writeln('\n${paint('32', '✓')} ${all.length} files: ${counts.join(', ')}');
  if (!dryRun && result.icons.values.contains(WriteStatus.written)) {
    o.writeln(
      '\nUse it as your small icon: '
      "AndroidInitializationSettings('${config.iconName}') "
      'or @drawable/${config.iconName}',
    );
  }
  return 0;
}
