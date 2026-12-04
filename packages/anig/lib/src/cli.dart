import 'dart:io';

import 'package:anig/anig.dart';
import 'package:anig/src/config.dart';
import 'package:anig/src/writer.dart';

int runCli(List<String> args, {Directory? projectDir}) {
  final dir = projectDir ?? Directory.current;

  if (args case ['--help' || '-h']) {
    stdout.writeln('Usage: anig [--help|-h]');
    return 0;
  }
  if (args.isNotEmpty) {
    stderr.writeln('Usage: anig [--help|-h]');
    return 64;
  }

  final pubspec = File('${dir.path}/pubspec.yaml');
  if (!pubspec.existsSync()) {
    stderr.writeln('Error: pubspec.yaml not found in ${dir.path}');
    return 78;
  }

  final AnigConfig anigConfig;
  try {
    anigConfig = AnigConfig.parse(pubspec.readAsStringSync());
  } on AnigException catch (e) {
    stderr.writeln(e.message);
    return 78;
  }

  if (!File('${dir.path}/${anigConfig.imagePath}').existsSync()) {
    stderr.writeln(
      'Error: Image path ${anigConfig.imagePath} does not exist in ${dir.path}',
    );
    return 78;
  }
  if (!Directory('${dir.path}/${anigConfig.outputDirectory}').existsSync()) {
    stderr.writeln(
      'Error: Output directory ${anigConfig.outputDirectory} does not exist in ${dir.path}',
    );
    return 78;
  }

  final file = File('${dir.path}/${anigConfig.imagePath}');
  final imageBytes = file.readAsBytesSync();
  final IconSet icons;
  try {
    icons = generateIcons(imageBytes, includeLdpi: anigConfig.includeLdpi);
  } on AnigException catch (e) {
    stderr.writeln(e.message);
    return 65;
  }

  for (final w in icons.warnings) {
    stderr.writeln('Warning: $w');
  }
  final writeStatuses = writeIcons(
    icons,
    resDir: Directory('${dir.path}/${anigConfig.outputDirectory}'),
    iconName: anigConfig.iconName,
  );
  for (final entry in writeStatuses.icons.entries) {
    stdout.writeln(
      '${entry.value.name} ${entry.key.directory}/${anigConfig.iconName}.png',
    );
  }
  stdout.writeln('${writeStatuses.keepFile.name} raw/keep_anig.xml');
  return 0;
}
