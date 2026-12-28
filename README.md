# vTools

A.J Labs' Android-first Flutter productivity and utility suite. This repository is a working initial release, not the full 16-tool production scope in the supplied product brief.

## Implemented in this build

- Material 3 app with Dashboard, Workspace, Education, and Settings navigation.
- Study task list: add, mark complete/incomplete, delete confirmation, SQLite persistence, and snackbar undo for deletion.
- Safe expression calculator using `math_expressions` (not code evaluation), with degree/radian mode and SQLite calculation-history storage.
- Dimension-aware unit conversion for the catalog in `lib/core/calculation_engine.dart`: length, area, volume, mass, temperature, time, speed, decimal byte multiples, and selected binary multiples.
- Live Gutendex book metadata search, language filtering, pagination, timeout/error/retry handling, and defensive response parsing. Gutendex is a public-domain book discovery API, not an LMS.
- Persisted light/dark/system theme choice through SharedPreferences.
- Core unit and JSON parsing tests.

## Not implemented (do not treat as functional)

This build does not yet implement quizzes, vocabulary/flashcards, expense management, contacts, gallery, QR generation/scanning, physical flashlight, audio recording, video playback, color recognition, categorized-name storage, or lecture timetable. It also does not include Arabic localization/RTL, reminders, full task editing/deadlines/search, clear-all-data/cache controls, or external book-link launching. No fake content is inserted to simulate these features. Camera, microphone, media, contacts, and torch permissions are consequently not requested.

## Requirements

- Flutter stable and Dart SDK compatible with `pubspec.yaml`.
- Android SDK/API 36 (Flutter's current compile SDK in this environment); Android Studio or command-line SDK tools.

## Build and test

```sh
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build apk --release
```

The release build currently uses Flutter's debug keystore signing configuration from the generated Android project. Replace this with a properly managed release signing setup before publishing; never commit signing keys.

## Dependencies

- `sqflite` and `path`: local SQLite persistence for tasks and calculator history.
- `shared_preferences`: persist the selected theme mode.
- `http`: Gutendex HTTP client.
- `math_expressions`: safe expression parser/evaluator.
- Flutter Material 3 widgets.

Android package/application ID is `com.ajlabs.vtools` (lowercase). The brief's `com.ajlabs.vTools` casing was normalized to lowercase to follow Android application-ID conventions.

## Privacy

User-entered study tasks and calculator calculations are kept in the app's local SQLite database. Book search terms are sent to `https://gutendex.com/`; no API credential is embedded. The app currently has only the Android Internet permission.
