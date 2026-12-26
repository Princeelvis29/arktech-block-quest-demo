# ARKTECH Block Quest — puzzle engine demo

A compact, asset-free Flutter portfolio edition of ARKTECH SOLUTIONS' own Block Quest project.

## What it demonstrates

- Dart game rules separated from Flutter widgets.
- Deterministic 8×8 board initialization, shape geometry and placement validation.
- Simultaneous row/column clearing, scoring, combo tracking and game-over detection.
- JSON serialization and validated restoration in the engine.
- Piece rotation and single-use undo, with a simple interactive web UI.
- Unit and widget regression tests.

The interface is a separate portfolio shell. It does not include the commercial game's artwork, audio, advertising, Android signing configuration, reward system or production releases. The UI keeps the current board in memory; JSON save/restore is demonstrated by tests rather than persistent storage.

## Run with Flutter

Use Flutter 3.47.8 with Dart 3.13.7, matching the validated CI environment.

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

To build a static web preview:

```bash
flutter build web --release
```

The original pure-Dart engine was extracted from the audited private repository baseline. Original engine tests were adapted to the new package name; additional engine and widget tests were authored for this sample.

## Publication checklist

- Confirm that ARKTECH SOLUTIONS owns the extracted code and has authority to publish it.
- Run analysis, the full test suite and the web build on a Flutter-enabled computer or GitHub Actions.
- Verified on Windows with Flutter 3.47.8 and Dart 3.13.7. Static analysis, 12 automated tests and the web release build passed. Manual gameplay confirmed piece placement, scoring and line clearing. GitHub Actions validation passed.
- Choose an appropriate license only after reviewing ownership and dependency terms.

No license grant is implied by this source-only package.

Selected engine baseline: 1e571c19ea74941a5bc19ac5017ae1c84a283a01.
