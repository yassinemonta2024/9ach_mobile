# 9ach!

9ach! is a local student marketplace built with Flutter. It uses in-memory
sample data, so no API, database, or account is required to run the demo.

## Run and verify

```powershell
flutter pub get
flutter run
flutter analyze
flutter test
```

## Code structure

- `lib/main.dart` starts the application and provides its shared state.
- `lib/app.dart` contains the screens and reusable UI widgets.
- `lib/models/` contains the simple marketplace data classes.
- `lib/data/` provides the local sample data.
- `lib/services/` contains search and recommendation logic.
- `lib/state/` owns shared marketplace state; individual screens keep their
  temporary state with `StatefulWidget` and `setState()`.

The navigation follows the course pattern: pages are opened with
`Navigator.push` and return with `Navigator.pop`.
