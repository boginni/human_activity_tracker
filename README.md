# Human Activity Tracker

An offline activity tracker for a Linux (GNOME on Wayland) desktop. A background
daemon records the focused app and window, active/idle/locked time and keyboard and
mouse activity counts into a local SQLite database; the Flutter app displays it.
Nothing leaves the machine, and typed text is never stored.

The Flutter app still contains the template's **URL shortener** example; it is
being replaced by the activity UI.

## Collector daemon

```bash
daemon/install/install.sh        # build, install the GNOME extension and the systemd user service
sudo usermod -aG input $USER     # once, so the daemon can count keyboard/mouse input
# then log out and back in (needed for both the group and the extension)
journalctl --user -u human-activity-tracker -f
```

| Part | What it does |
| --- | --- |
| `daemon/` | Dart CLI: heartbeat every 2 s, tray icon with pause/resume/quit |
| `gnome-extension/` | Exposes the focused window over D-Bus (Wayland hides it otherwise) |
| `packages/activity_database/` | Schema and tables shared by the daemon and the app |

Data: `~/.local/share/human_activity_tracker/activity.db`.

## Project structure

```
lib/
  main.dart
  src/
    domain/      # entities, params, repository contracts, EnvironmentSettings
    external/    # datasources, models, repository implementations, interceptors
    ui/          # app shell, routes, pages, controllers/stores, components
packages/
  activity_database/         # SQLite schema shared by daemon and app
  app_assets/                # images and other assets + generated accessors
  app_design_system/         # shared widgets (atoms)
  app_l10n/                  # ARB files + generated localizations
test/                        # unit and golden tests mirroring lib/src
daemon/                      # background collector (Dart CLI) + systemd unit
gnome-extension/             # focused-window D-Bus service for GNOME Shell
icons/                       # launcher icons for Android / iOS / Web
```

`custom_go_router` (typed routes) and `error_handler_with_result` (`Result` / `Failure`)
are shared with other projects: clone `feature_support_lib` next to this folder.

## Getting started

```bash
flutter pub get
flutter run
```

Runtime configuration is read with `String.fromEnvironment` in
`lib/src/domain/environment_settings.dart` (for example `--dart-define=BASE_URL=...`).
`example.env` lists the expected keys.

### Tests

```bash
flutter test                    # all tests
flutter test --update-goldens   # regenerate golden images
```

### Localization

Edit the ARB files in `packages/app_l10n/lib/src/l10n/`, then run:

```bash
cd packages/app_l10n && flutter gen-l10n
```

### Assets

Put files in `packages/app_assets/assets/<folder>/`, then regenerate the accessors:

```bash
cd packages/app_assets && dart run scripts/generate_sources.dart
```

## Starting a new project from this template

1. Clone the repo into a new folder and reset the git history if you want:
   `rm -rf .git && git init`.
2. Rename the app. Replace these placeholders with your own values:
   | Placeholder | Where |
   |---|---|
   | `human_activity_tracker` (Dart package name) | `pubspec.yaml` and every `package:human_activity_tracker/` import |
   | `com.example.human_activity_tracker` | `android/app/build.gradle.kts` (`namespace`, `applicationId`) and the Kotlin package folder `android/app/src/main/kotlin/com/example/human_activity_tracker/` |
   | `com.example.humanActivityTracker` | `PRODUCT_BUNDLE_IDENTIFIER` in `ios/Runner.xcodeproj/project.pbxproj` |
   | `Human Activity Tracker` | Display name in `ios/Runner/Info.plist`, the app title in `lib/src/ui/app/app_widget.dart` and `app_title` in the ARB files |
   | `human_activity_tracker` (label) | `android:label` in `android/app/src/main/AndroidManifest.xml` |
3. Replace the launcher icons in `icons/` and the platform folders.
4. Remove or replace the example URL shortener feature (`lib/src/**/shorten*`,
   `lib/src/ui/home`, `lib/src/ui/history` and their tests).
