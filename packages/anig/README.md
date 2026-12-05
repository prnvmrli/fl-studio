# anig

**A**ndroid **N**otification **I**con **G**enerator. Give it one transparent
PNG. It writes a correct notification small icon for every Android density,
plus a keep file so release builds don't strip the icon.

![Source logo on the left, generated white notification icon on the right](doc/before_after.png)

*Left: `example/assets/notification.png`. Right: the generated xxxhdpi icon
(96 px, shown at 2×). Colour is dropped, transparency is kept, and empty
margins are trimmed.*

On a real device (Android 17 emulator, release build of the
[example app](example/)):

![Status bar: the anig icon shows as a clean "a"; a logo with a background shows as a solid square](doc/status_bar.png)

<img src="doc/demo.gif" width="300" alt="Tapping 'anig icon' in the example app; the generated icon appears in the status bar">

## Setup

```sh
dart pub add dev:anig
```

anig is a **dev dependency** even though its output ships in your APK. The
tool and its output are separate:

- You run anig on your machine. It writes plain PNG and XML files into
  `android/`, and you commit them.
- Gradle packages those files like any other Android resource. Your app never
  imports `package:anig`, and the notification plugin finds the icon by name.

Listing it under `dependencies` would add anig's own dependencies (`image`,
`yaml`) to your app's dependencies, where their version limits can clash with
your other packages. If your project is a published package, it would also
install them for everyone who uses it. Release builds don't need anig at all,
because the generated files are already in the repo.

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
| `image_path` | yes | none | A PNG with a transparent background. |
| `icon_name` | no | `ic_notification` | Becomes the Android resource name, so it must match `^[a-z][a-z0-9_]*$`. |
| `output_directory` | no | `android/app/src/main/res` | Must already exist. |
| `include_ldpi` | no | `false` | Also write `drawable-ldpi`. See [LDPI](#ldpi). |

**Paths are relative to the folder that contains `pubspec.yaml`**, which is
also the folder you run anig from. Don't use absolute paths.

Then generate:

```sh
dart run anig
```

```text
assets/notification.png → android/app/src/main/res

  written    drawable-mdpi/ic_notification.png     24×24
  ...
  written    drawable-xxxhdpi/ic_notification.png  96×96
  written    raw/keep_anig.xml

✓ 6 files: 6 written
```

Your project afterwards:

```text
my_app/
├── pubspec.yaml                  ← anig: block
├── assets/
│   └── notification.png          ← your source (input)
└── android/app/src/main/res/
    ├── drawable-mdpi/ic_notification.png     ← generated
    ├── drawable-hdpi/ic_notification.png     ← generated
    ├── drawable-xhdpi/ic_notification.png    ← generated
    ├── drawable-xxhdpi/ic_notification.png   ← generated
    ├── drawable-xxxhdpi/ic_notification.png  ← generated
    └── raw/keep_anig.xml                     ← generated
```

The source PNG doesn't need to be listed under `flutter: assets:`. anig reads it
from disk, and Flutter never bundles it.

## What anig overwrites

anig writes **only** these paths inside `output_directory`:

- `drawable-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/<icon_name>.png`
- `drawable-ldpi/<icon_name>.png`, only when `include_ldpi: true`
- `raw/keep_anig.xml`

If one of those files already exists, anig replaces it, even if you made it by
hand. Each file is written to a `.tmp` file next to it and then renamed, so a
crash never leaves a half-written file. Each row of the output shows one
status:

| Status | Meaning |
|---|---|
| `written` | The file didn't exist. |
| `updated` | The file existed with different contents and was replaced. |
| `unchanged` | The bytes were identical, so the file wasn't touched. |

anig never deletes files. If you change `icon_name`, or turn `include_ldpi`
off, delete the old PNGs yourself.

## CLI reference

| Command | Does |
|---|---|
| `dart run anig` | Reads `pubspec.yaml` in the current folder and generates the icons. |
| `dart run anig --help` (`-h`) | Prints usage, config keys and exit codes. |
| `dart run anig --version` (`-v`) | Prints the anig version. |
| `dart run anig --check` | Writes nothing. Exits `1` if any generated file is missing or out of date. For CI. |
| `dart run anig --dry-run` | Writes nothing. Shows what a real run would write or update. |
| `dart run anig --validate` | Checks the `anig:` config and the source image, then stops. Writes nothing. |
| `dart run anig --verbose` | Also prints the resolved config, absolute paths, source size and output byte sizes. Combines with any mode above. |

Use at most one of `--check`, `--dry-run` and `--validate`. Any other argument
is an error (exit code `64`).

### Exit codes

| Code | Meaning |
|---|---|
| `0` | Success. Warnings, if any, go to stderr. |
| `1` | `--check` only: generated files are missing or out of date. |
| `64` | Bad arguments: an unknown flag, or more than one of `--check`, `--dry-run`, `--validate`. |
| `65` | Unusable image: not a PNG, or fully transparent. |
| `78` | Configuration problem. See the table below. |

### Common errors

| Message | Fix |
|---|---|
| `no pubspec.yaml in <dir>` | `cd` into your Flutter app's root folder first. |
| `anig section is required in pubspec.yaml` | Add the `anig:` block. Make sure it isn't nested under `flutter:`. |
| `image_path is required in pubspec.yaml` | Add `image_path:` to the `anig:` block. |
| `image_path "…" does not exist` | The path is relative to `pubspec.yaml`. Check the spelling and case. |
| `output_directory "…" does not exist` | Run `flutter create --platforms=android .` first, or fix the path. |
| `Invalid icon_name …` | Use lowercase letters, digits and `_`, and start with a letter. |
| `source is not a valid PNG image` | Export the image as PNG. A renamed JPEG or WebP won't work. |
| `source is fully transparent` | The image has no visible pixels. |

### Checking in CI

anig's output is deterministic. `--check` fails the build when someone changes
the source PNG or the `anig:` config but forgets to regenerate and commit the
icons.

GitHub Actions:

```yaml
- uses: subosito/flutter-action@v2
  with:
    channel: stable
- run: flutter pub get
- run: dart run anig --check
```

GitLab CI:

```yaml
notification-icons:
  image: ghcr.io/cirruslabs/flutter:stable
  script:
    - flutter pub get
    - dart run anig --check
```

Any other CI works the same way: install Flutter, run `flutter pub get`, then
`dart run anig --check`.

## How the icon is built

### Why white + alpha

Android draws the notification small icon from its **alpha channel only** and
tints it with a system colour. Colours in the PNG are ignored. anig therefore
sets every pixel's RGB to white and keeps each pixel's alpha exactly:

- A fully opaque pixel (alpha 255) becomes solid white.
- A half-transparent edge pixel (say alpha 128) becomes half-transparent white.
  Anti-aliased edges stay smooth.
- A transparent pixel stays transparent.

So detail must come from **transparency**, not colour. In the example logo, the
pink dot and the ring around it are separated by transparent pixels, so they
survive. Two touching opaque shapes of different colours merge into one white
blob.

Tested on an Android 17 emulator with the [example app](example/) (see the
status bar image at the top):

- The anig icon rendered as a clean silhouette of the logo.
- The same logo flattened onto a white background rendered as a solid square.
- A full-colour logo that already has a transparent background, like Flutter's
  default launcher icon, also renders as a silhouette. Android ignores its
  colours. anig still adds the trimming, padding and density sizes.

To add colour, use the notification's accent colour (for example
`AndroidNotificationDetails(color: ...)` in flutter_local_notifications), or
show a full-colour image as the large icon.

### Fully opaque images

If no pixel in the source is transparent, the image almost certainly has a
background, such as a white square behind the logo. Every pixel becomes white,
so the icon renders as a **solid square**. anig warns about this but still
generates the files. Fix it by removing the background in your image editor
and exporting a PNG with transparency.

### Canvas and padding

anig trims transparent margins from the source, scales the artwork to fit
**22 dp**, and centres it on a **24 dp** transparent canvas:

![The generated xxxhdpi icon at 4× zoom: grey border marks the 24 dp canvas, dashed blue border marks the 22 dp artwork area, leaving 1 dp of padding on each side](doc/canvas.png)

Aspect ratio is kept. A wide logo fills 22 dp across and is centred
vertically.

### Densities

One dp is a different number of pixels on different screens. Android picks
the folder that matches the device. Here are the example icons at their real
pixel sizes:

![The generated icon at mdpi 24 px, hdpi 36 px, xhdpi 48 px, xxhdpi 72 px and xxxhdpi 96 px, drawn at actual size](doc/densities.png)

| Directory | Scale | Canvas | Artwork area |
|---|---|---|---|
| `drawable-ldpi` (opt-in) | 0.75× | 18 px | 17 px |
| `drawable-mdpi` | 1× | 24 px | 22 px |
| `drawable-hdpi` | 1.5× | 36 px | 33 px |
| `drawable-xhdpi` | 2× | 48 px | 44 px |
| `drawable-xxhdpi` | 3× | 72 px | 66 px |
| `drawable-xxxhdpi` | 4× | 96 px | 88 px |

The 24 dp canvas and 22 dp artwork area are anig's convention, not an Android
mandate.

Use a source whose artwork is **at least 88 px** on its longest visible side.
Smaller artwork is upscaled for xxxhdpi and may look blurry, and anig warns
about it.

### LDPI

Almost no ldpi devices are still in use, and Android scales the mdpi icon down
when no ldpi one exists. Leave `include_ldpi` off unless you target ldpi
hardware and want a hand-tuned 18 px icon.

## Release builds: the keep file

Flutter release builds run R8 with resource shrinking on. The example app sets
nothing to enable it.
The shrinker deletes any resource it can't find a reference to. Notification
plugins look up the small icon **by name, at runtime**, for example
`AndroidInitializationSettings('ic_notification')`. That string isn't a
resource reference, so the shrinker deletes the icon. The notification then
silently shows no icon. Debug builds don't shrink, so they look fine.

anig writes `res/raw/keep_anig.xml` to prevent this. With the default
`icon_name`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/ic_notification" />
```

With `icon_name: ic_stat_chat`, it keeps `@drawable/ic_stat_chat` instead. The
file always keeps exactly one icon, the current `icon_name`. If you rename the
icon, the old name is no longer protected.

**When you need it:** whenever resource shrinking is on and the icon is only
referenced by name from Dart. Most Flutter apps fall in this group. The file
is harmless when shrinking is off, so commit it either way. The keep file
itself isn't packaged into the APK.

### Verify a release APK

```sh
flutter build apk --release
"$ANDROID_HOME"/build-tools/<version>/aapt2 dump resources \
  build/app/outputs/flutter-apk/app-release.apk | grep ic_notification
```

You should see `drawable/ic_notification` with one entry per density. Use
`aapt2` rather than `unzip -l`: release builds may shorten resource file paths
in the APK, so the file names won't match.

Tested on the example app (Flutter 3.50, AGP 9.3.1):

- **Without the keep file**, `ic_notification` was stripped.
- **With it**, `ic_notification` was present at all 5 densities as real PNGs
  (490 B to 1.6 KB).

### AGP versions

`tools:keep` in a `res/raw` XML file is the mechanism Android documents for
every AGP version with a resource shrinker. Release builds of the example, with
nothing changed but the AGP version:

| AGP | Without keep file | With keep file |
|---|---|---|
| 9.0.1 | stripped | kept, 5 densities |
| 9.3.1 | stripped | kept, 5 densities |
| 9.5.3 | stripped | kept, 5 densities |

The repo's CI repeats this on every change, on Flutter stable and beta. See
Android's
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
