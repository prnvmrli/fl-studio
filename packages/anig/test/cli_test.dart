import 'dart:io';

import 'package:anig/src/cli.dart';
import 'package:image/image.dart';
import 'package:test/test.dart';

void main() {
  late Directory project;

  setUp(() {
    project = Directory.systemTemp.createTempSync('anig_cli');
    Directory(
      '${project.path}/android/app/src/main/res',
    ).createSync(recursive: true);
    Directory('${project.path}/assets').createSync();
    final logo = fillRect(
      Image(width: 100, height: 100, numChannels: 4),
      x1: 5,
      y1: 5,
      x2: 94,
      y2: 94,
      color: ColorRgba8(200, 30, 30, 255),
    );
    File('${project.path}/assets/logo.png').writeAsBytesSync(encodePng(logo));
    File(
      '${project.path}/pubspec.yaml',
    ).writeAsStringSync('name: demo\nanig:\n  image_path: assets/logo.png\n');
  });
  tearDown(() => project.deleteSync(recursive: true));

  group('cli', () {
    test('runCli returns 0 on success', () {
      final exitCode = runCli([], projectDir: project);
      expect(exitCode, equals(0));
      expect(
        File(
          '${project.path}/android/app/src/main/res/drawable-mdpi/ic_notification.png',
        ).existsSync(),
        isTrue,
      );
    });

    test('prints a summary, then reports unchanged on rerun', () {
      final out = StringBuffer();
      runCli([], projectDir: project, out: out);
      expect(out.toString(), contains('✓ 6 files: 6 written'));

      final rerun = StringBuffer();
      runCli([], projectDir: project, out: rerun);
      expect(rerun.toString(), contains('✓ 6 files: 6 unchanged'));
      expect(rerun.toString(), contains('drawable-xxxhdpi'));
    });

    test('first run shows the usage hint; rerun does not', () {
      final first = StringBuffer();
      runCli([], projectDir: project, out: first);
      expect(
        first.toString(),
        contains("AndroidInitializationSettings('ic_notification')"),
      );

      final rerun = StringBuffer();
      runCli([], projectDir: project, out: rerun);
      expect(rerun.toString(), isNot(contains('Use it')));
    });

    test(
      '--version matches pubspec.yaml (melos preCommit hook keeps it synced)',
      () {
        final pubspecVersion = RegExp(
          r'^version: (\S+)$',
          multiLine: true,
        ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
        final out = StringBuffer();
        expect(runCli(['--version'], projectDir: project, out: out), 0);
        expect(out.toString().trim(), 'anig $pubspecVersion');
      },
    );

    test('unknown argument goes to stderr with exit 64', () {
      final out = StringBuffer();
      final err = StringBuffer();
      expect(runCli(['--bogus'], projectDir: project, out: out, err: err), 64);
      expect(out.toString(), isEmpty);
      expect(
        err.toString(),
        startsWith('error: unexpected argument "--bogus"'),
      );
    });

    test('--check exits 1 before generating, 0 after, and never writes', () {
      final mdpi = File(
        '${project.path}/android/app/src/main/res/drawable-mdpi/ic_notification.png',
      );
      final err = StringBuffer();
      expect(runCli(['--check'], projectDir: project, err: err), 1);
      expect(err.toString(), contains('out of date'));
      expect(mdpi.existsSync(), isFalse);

      runCli([], projectDir: project);
      final out = StringBuffer();
      expect(runCli(['--check'], projectDir: project, out: out), 0);
      expect(out.toString(), contains('6 files up to date'));
    });

    test('--dry-run reports changes without writing', () {
      final out = StringBuffer();
      expect(runCli(['--dry-run'], projectDir: project, out: out), 0);
      expect(out.toString(), contains('dry run, nothing written'));
      expect(out.toString(), contains('6 files: 6 written'));
      expect(
        Directory(
          '${project.path}/android/app/src/main/res',
        ).listSync(recursive: true),
        isEmpty,
      );
    });

    test('--validate checks config and image only', () {
      final out = StringBuffer();
      expect(runCli(['--validate'], projectDir: project, out: out), 0);
      expect(out.toString(), contains('are valid'));
      File('${project.path}/assets/logo.png').writeAsStringSync('not a png');
      expect(runCli(['--validate'], projectDir: project), 65);
    });

    test('--verbose prints resolved config and byte sizes', () {
      final out = StringBuffer();
      expect(runCli(['--verbose'], projectDir: project, out: out), 0);
      expect(out.toString(), contains('100×100 px'));
      expect(out.toString(), contains('include_ldpi      false'));
      expect(out.toString(), matches(RegExp(r'96×96\s+\d+ B')));
    });

    test('two modes at once is exit 64', () {
      expect(runCli(['--check', '--dry-run'], projectDir: project), 64);
    });

    test('returns 78 when pubspec.yaml has no anig: block', () {
      File('${project.path}/pubspec.yaml').writeAsStringSync('name: demo\n');
      expect(runCli([], projectDir: project), 78);
    });

    test('returns 65 when the image is not a PNG', () {
      File('${project.path}/assets/logo.png').writeAsStringSync('not a png');
      expect(runCli([], projectDir: project), 65);
    });
  });
}
