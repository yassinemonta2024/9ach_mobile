# 9ach! frontend scope

## Architecture

- `lib/core/`: semantic color theme and light/dark themes.
- `lib/models/`: Firebase-ready domain models for users, listings, conversations, offers and transaction states.
- `lib/data/`: a replaceable local mock repository with listing specifications and marketplace metadata.
- `lib/services/`: deterministic, explainable local discovery and recommendation ranking.
- `lib/state/`: Provider application state for theme, locale, favorites, listing views, listings and simulated offers.
- `lib/app.dart`: presentation and navigation for the local frontend demonstration, including discovery, details, offers and publishing.

Firebase Authentication, Firestore, Storage, and FCM are deliberately not connected: this frontend runs with mock data and no credentials. Replace `MockMarketplaceRepository` with Firebase-backed repositories in a later integration slice. Real photo upload, realtime conversation sync, server-side role authorization, persistent saved searches and push notifications remain Firebase-phase work.

## Requirements coverage

| Requirement | Local frontend coverage |
| --- | --- |
| Onboarding, login, registration, password reset | Navigable local screens and validation-ready form fields |
| Home, categories, search, product detail | Ranked local discovery, accent-insensitive search, category/budget filters, rich product cards and details |
| Favorites, messages, chat | Local state toggles and simulated message sending; offer history is ready in shared state |
| Create listing and my listings | Guided three-step local publication, shared-state publishing and listing status management |
| Offers and reservations | Validated local offers; acceptance reserves an available listing and rejects competing pending offers |
| Negotiation, pickup and reviews | Conversation offer cards support local counteroffers, pickup confirmation and one eligible review |
| Saved searches and comparison | Local saved-search state plus up-to-three, same-category comparison |
| University and profile context | Selectable local campus context and state-driven buyer/seller dashboard |
| Notifications | Readable local notification center linked to relevant listings |
| Profile, edit profile, reviews | Personal/public profile routes and review interface |
| Notifications, reporting, settings | Local presentation flows, dark theme and language state toggles |
| Admin and category management | Separate moderation entry point with local-only scope |

## Verification

`dart format lib test`, `flutter analyze`, `flutter test`, and `flutter build apk --debug` pass locally. The expanded home screen was installed and inspected on the Android emulator.
