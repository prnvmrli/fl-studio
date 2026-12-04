# anig

**A**ndroid **N**otification **I**con **G**enerator. Turns one transparent PNG
into white, alpha-preserving notification small icons for every Android
density, plus a keep file so release builds don't strip them.

## Setup

Add anig as a dev dependency:

```sh
dart pub add dev:anig
```

Add an `anig:` block to your app's `pubspec.yaml`:

```yaml
anig:
  image_path: assets/notification.png   # required
  icon_name: ic_notification            # default: ic_notification
  output_directory: android/app/src/main/res  # default shown
  include_ldpi: false                   # default: false
```

| Key | Required | Default | Notes |
|---|---|---|---|
| `image_path` | yes | none | A PNG with a transparent background, relative to `pubspec.yaml`. |
| `icon_name` | no | `ic_notification` | Becomes the Android resource name, so it must match `^[a-z][a-z0-9_]*$`. |
| `output_directory` | no | `android/app/src/main/res` | Must already exist. |
| `include_ldpi` | no | `false` | Also write `drawable-ldpi`. |

Then run, from the folder containing `pubspec.yaml`:

```sh
dart run anig
```

Each output file is printed with its status:

```text
assets/notification.png → android/app/src/main/res

  written    drawable-mdpi/ic_notification.png     24×24
  ...
  written    drawable-xxxhdpi/ic_notification.png  96×96
  written    raw/keep_anig.xml

✓ 6 files: 6 written
```

Run `dart run anig --help` for the config keys and exit codes.

The status is `written` (new), `updated` (contents changed) or `unchanged`
(identical bytes, not rewritten). anig only writes its own files. Other files
in `res/` are left alone, and files are replaced atomically.

### Exit codes

| Code | Meaning |
|---|---|
| `0` | Success (warnings, if any, go to stderr) |
| `64` | Bad arguments. The only accepted flag is `--help` / `-h` |
| `65` | The image can't be used: not a PNG, or fully transparent |
| `78` | Configuration problem: no `pubspec.yaml`, missing or invalid `anig:` block, missing image, or missing output directory |

## Output

Artwork is trimmed to its visible pixels, fitted into a 22 dp area, and centred
on a 24 dp canvas:

| Directory | Size |
|---|---|
| `drawable-ldpi` (opt-in) | 18 px |
| `drawable-mdpi` | 24 px |
| `drawable-hdpi` | 36 px |
| `drawable-xhdpi` | 48 px |
| `drawable-xxhdpi` | 72 px |
| `drawable-xxxhdpi` | 96 px |

This table is anig's convention, not an Android mandate.

Warnings, which don't stop generation:

- **Fully opaque image:** the image probably has a background, which will
  render as a solid square.
- **Small artwork:** artwork smaller than 88 px is upscaled for xxxhdpi and may
  look blurry. Use a source at least 88 px on its longest visible side.

## Why white + alpha

Android draws the notification small icon from its **alpha channel only** and
tints it with a system colour. Colours in the PNG are ignored. anig therefore
sets every pixel's RGB to white and keeps the source alpha, so anti-aliased
edges stay smooth.

Tested on an Android 17 emulator with the
[example app](example/):

- The anig icon rendered as a clean silhouette of the logo.
- A full-colour, fully opaque launcher icon used as the small icon rendered as
  a solid, single-colour shape.

To add colour, use the notification's accent colour (for example
`AndroidNotificationDetails(color: ...)` in flutter_local_notifications), or
show a full-colour image as the large icon.

## Release builds: the keep file

Release builds run R8, and from AGP 9.3 resource shrinking is on by default.
Notification plugins look up the small icon **by name** at runtime, so the
shrinker sees no reference to it and can delete it. The notification then
silently shows no icon.

anig writes `res/raw/keep_anig.xml` to prevent this:

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/ic_notification" />
```

Tested on the example app (Flutter 3.50, AGP 9.3.1) with
`flutter build apk --release` and `aapt2 dump resources`:

- **Without the keep file**, `ic_notification` was stripped.
- **With it**, `ic_notification` was present at all 5 densities as real PNGs
  (490 B to 1.6 KB).

The keep file itself is not packaged into the APK. See Android's
[Customize which resources to keep](https://developer.android.com/topic/performance/app-optimization/customize-which-resources-to-keep).

## Using the icon with flutter_local_notifications

```dart
const settings = InitializationSettings(
  android: AndroidInitializationSettings('ic_notification'),
);
await FlutterLocalNotificationsPlugin().initialize(settings: settings);
```

flutter_local_notifications 23.x needs `compileSdk = 37` and core library
desugaring in `android/app/build.gradle.kts`:

```kotlin
android {
    compileSdk = 37
    compileOptions {
        isCoreLibraryDesugaringEnabled = true
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

## Library use

```dart
import 'package:anig/anig.dart';

final result = generateIcons(pngBytes, includeLdpi: false);
result.warnings.forEach(print);
for (final MapEntry(key: density, value: bytes) in result.pngs.entries) {
  // write bytes to <res>/${density.directory}/ic_notification.png
}
```

`generateIcons` throws `AnigException` for unusable input.
