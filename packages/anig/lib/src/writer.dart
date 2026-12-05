import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anig/src/density.dart';
import 'package:anig/src/generator.dart';

enum WriteStatus { written, updated, unchanged }

({Map<Density, WriteStatus> icons, WriteStatus keepFile}) writeIcons(
  IconSet icons, {
  required Directory resDir,
  required String iconName,
  bool dryRun = false,
}) {
  final iconStatuses = <Density, WriteStatus>{};
  for (final entry in icons.pngs.entries) {
    final density = entry.key;
    final png = entry.value;

    final file = File('${resDir.path}/${density.directory}/$iconName.png');
    final WriteStatus status = _writeIfChanged(file, png, dryRun);
    iconStatuses[density] = status;
  }

  final xml =
      '''
<?xml version="1.0" encoding="utf-8"?>
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/$iconName" />
''';

  final keepFileStatus = _writeIfChanged(
    File('${resDir.path}/raw/keep_anig.xml'),
    utf8.encode(xml),
    dryRun,
  );

  return (icons: iconStatuses, keepFile: keepFileStatus);
}

/// Returns what writing [bytes] to [file] would do; writes only if not [dryRun].
WriteStatus _writeIfChanged(File file, Uint8List bytes, bool dryRun) {
  if (!file.existsSync()) {
    if (dryRun) return WriteStatus.written;
    file.parent.createSync(recursive: true);
    File('${file.path}.tmp')
      ..writeAsBytesSync(bytes)
      ..renameSync(file.path);
    return WriteStatus.written;
  }
  final existing = file.readAsBytesSync();
  if (_sameBytes(existing, bytes)) {
    return WriteStatus.unchanged;
  }
  if (dryRun) return WriteStatus.updated;
  File('${file.path}.tmp')
    ..writeAsBytesSync(bytes)
    ..renameSync(file.path);
  return WriteStatus.updated;
}

bool _sameBytes(Uint8List a, Uint8List b) {
  if (a.lengthInBytes != b.lengthInBytes) return false;
  for (var i = 0; i < a.lengthInBytes; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
