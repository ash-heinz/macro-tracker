# Macro Tracker

A local-first Flutter nutrition diary for Android and iOS. Personal targets, food logs and measurements live on the device. The interface uses native system type, flat colors and Material controls.

## Run

Install Flutter 3.38.5 (Dart 3.10) and Python 3.9+. Configure the Android SDK or, on macOS, Xcode. From the repository root:

```sh
python tool/bootstrap.py
flutter pub get
flutter run
```

The bootstrap generates the standard Android and iOS runners using the installed Flutter SDK. It can be run again safely. Device builds use the package identifier prefix `app.macrotracker`. Run `flutter analyze`, `flutter test`, then `flutter build apk --release --split-per-abi` for smaller architecture-specific Android releases. Distribution requires your own signing configuration.

## Milestones

- Set up the mobile project, reproducible native runner generation and release verification workflow.
