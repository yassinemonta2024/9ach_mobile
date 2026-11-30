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

The code is organised by feature. Each screen lives in its own folder with
the widgets only it uses, and anything reused across features goes in
`shared/` or `core/`.

```
lib/
├── main.dart                 # Entry point: provides AppController
├── app.dart                  # MaterialApp, theme, first route
├── core/
│   ├── navigation/           # go()/goReplace() + app-wide page transition
│   ├── theme/                # AppColors palette and ThemeData
│   └── utils/                # Formatters (price, dates, condition labels)
├── models/                   # Plain data classes (Listing, ChatMessage, …)
├── data/                     # In-memory sample data (mock repository)
├── services/                 # Search and recommendation logic
├── state/                    # AppController (shared state, ChangeNotifier)
├── shared/widgets/           # Reusable UI: ListingCard, Avatar, FadeSlideIn…
└── features/
    ├── onboarding/  auth/  shell/  home/  search/
    ├── listing/              # Detail screen, offer sheet, seller card
    ├── messages/             # Conversation list, chat screen + widgets/
    ├── sell/  favorites/  profile/  reviews/  notifications/  report/
```

`test/` mirrors this layout: `state/` and `services/` hold unit tests, and
`features/` holds widget tests for the main user flows.

### Conventions

- **Navigation**: open pages with `go(context, Page())` and replace the
  current route with `goReplace(...)`. Every route gets the soft
  slide-and-fade transition from `core/navigation/app_navigation.dart`.
- **State**: shared data lives in `AppController` and is read with
  `context.watch`/`context.read`. Temporary UI state stays in the widget
  (`StatefulWidget` + `setState`).
- **Animations**: use `FadeSlideIn` for entrance and stagger effects. All
  motion respects the system "reduce motion" setting.
- **Imports**: always use `package:nineach/...` paths, never relative ones.
- **Messaging**: one `Conversation` per listing, with id = listing id.
  `ChatMessage`s carry a `senderId`, so bubbles, unread counts and previews
  all come from the same data.
