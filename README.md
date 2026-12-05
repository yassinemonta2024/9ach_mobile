# 9ach!

9ach! is a student marketplace built with Flutter. Firebase powers the
authenticated marketplace flows; the app also has local fallbacks for isolated
widget tests and previews.

## Team test access

The Firebase project is `nineach-dev` and the Cloud Firestore database used by
the app is `nineeach26`.

| Purpose | Test identity |
| --- | --- |
| Admin / moderation | `admin@9ach.com` |
| Demo buyer | `demo@nineach.test` |

Passwords, Firebase Admin service-account files, API keys, and other secrets
are deliberately **not** stored in this public repository. Request the current
test credentials from the project owner through the team's password manager or
an encrypted private channel. Do not paste them into GitHub, issues, pull
requests, or screenshots.

Before running Firebase-backed flows, request access to the Firebase project
and generate or obtain the local Firebase configuration files. They are ignored
by Git to prevent another credential leak. See the full
[team access guide](docs/TEAM_ACCESS.md) for the complete test-account list and
safe access procedure.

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
