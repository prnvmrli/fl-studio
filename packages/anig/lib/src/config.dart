import 'package:anig/src/generator.dart';
import 'package:yaml/yaml.dart';

class AnigConfig {
  final String imagePath;
  final String iconName;
  final String outputDirectory;
  final bool includeLdpi;

  const AnigConfig({
    required this.imagePath,
    required this.iconName,
    required this.outputDirectory,
    required this.includeLdpi,
  });

  static AnigConfig parse(String pubspecText) {
    final yaml = loadYaml(pubspecText);

    final anig = switch (yaml['anig']) {
      YamlMap map => map,
      null => throw AnigException('anig section is required in pubspec.yaml'),
      _ => throw AnigException('anig section must be a map in pubspec.yaml'),
    };

    final imagePath = switch (anig['image_path']) {
      String path => path,
      _ => throw AnigException('image_path is required in pubspec.yaml'),
    };

    final iconName = switch (anig['icon_name']) {
      null => 'ic_notification',
      String n when RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(n) => n,
      _ => throw AnigException(
        'Invalid icon_name in pubspec.yaml. It must start with a lowercase '
        'letter and contain only lowercase letters, numbers, and underscores.',
      ),
    };

    final outputDirectory = switch (anig['output_directory']) {
      null => 'android/app/src/main/res',
      String dir => dir,
      _ => throw AnigException(
        'Invalid output_directory in pubspec.yaml. It must be a string.',
      ),
    };

    final includeLdpi = switch (anig['include_ldpi']) {
      null => false,
      bool b => b,
      _ => throw AnigException(
        'Invalid include_ldpi in pubspec.yaml. It must be a boolean.',
      ),
    };

    return AnigConfig(
      imagePath: imagePath,
      iconName: iconName,
      outputDirectory: outputDirectory,
      includeLdpi: includeLdpi,
    );
  }
}
