import 'dart:io';

import 'package:anig/anig.dart';
import 'package:anig/src/config.dart';
import 'package:anig/src/version.dart';
import 'package:anig/src/writer.dart';

const _help = '''
Generate Android notification small icons from one transparent PNG.

Usage: dart run anig [options]

Options:
  -h, --help       Show this help.
  -v, --version    Print the anig version.

Configuration (pubspec.yaml):
  anig:
    image_path: assets/notification.png         # required
    icon_name: ic_notification                  # default
    output_directory: android/app/src/main/res  # default
    include_ldpi: false                         # default

Exit codes:
  0   success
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
  if (args.isNotEmpty) {
    return fail(
      64,
      'unexpected argument "${args.first}".\n'
      'Run "dart run anig --help" for usage.',
    );
  }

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

  final IconSet icons;
  try {
    icons = generateIcons(
      image.readAsBytesSync(),
      includeLdpi: config.includeLdpi,
    );
  } on AnigException catch (ex) {
    return fail(65, ex.message);
  }

  for (final w in icons.warnings) {
    e.writeln('${paint('33', 'warning:')} $w');
  }

  final result = writeIcons(icons, resDir: resDir, iconName: config.iconName);

  o.writeln('${config.imagePath} → ${config.outputDirectory}\n');
  void row(WriteStatus status, String path, [String size = '']) {
    final label = status.name.padRight(9);
    final colored = status == WriteStatus.unchanged
        ? paint('2', label)
        : paint('32', label);
    o.writeln('  $colored  ${path.padRight(38)}$size'.trimRight());
  }

  for (final MapEntry(key: density, value: status) in result.icons.entries) {
    row(
      status,
      '${density.directory}/${config.iconName}.png',
      '${density.size}×${density.size}',
    );
  }
  row(result.keepFile, 'raw/keep_anig.xml');

  final all = [...result.icons.values, result.keepFile];
  final counts = [
    for (final s in WriteStatus.values)
      if (all.where((x) => x == s).length case final n when n > 0)
        '$n ${s.name}',
  ];
  o.writeln('\n${paint('32', '✓')} ${all.length} files: ${counts.join(', ')}');
  if (result.icons.values.contains(WriteStatus.written)) {
    o.writeln(
      '\nUse it as your small icon: '
      "AndroidInitializationSettings('${config.iconName}') "
      'or @drawable/${config.iconName}',
    );
  }
  return 0;
}
