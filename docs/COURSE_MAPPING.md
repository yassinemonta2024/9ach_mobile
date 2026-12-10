# 9ach! – where each course chapter is used

Course: *Développement Mobile avec Flutter*, LI3 ESSTHS, Ben Khlifa Hamza (Chapitres 2–5).
Checked against the chapter PDFs on 2026-12-11. Line numbers are for branch `course-alignment`.

## Chapitre 2 – Widgets

| Course section | In 9ach! |
|---|---|
| 3.1 `main()` + `runApp()` | `lib/main.dart:18` |
| 3.3 `MaterialApp` | `lib/app.dart:13` |
| 2.1 / 2.2 Stateless / Stateful | `NineachApp` (stateless) `lib/app.dart:6`; `ChatScreen` (stateful) `lib/features/messages/chat_screen.dart` |
| 3.4 `Scaffold`, 6.1 `AppBar` | every screen, e.g. `lib/features/messages/messages_screen.dart` |
| 4.3 `Image` (network / asset) | `lib/features/listings/listing_detail_screen.dart:296`, `lib/features/auth/widgets/auth_widgets.dart:19` |
| 5.1–5.4 `Column`, `Row`, `Expanded` | `lib/features/activity/activity_screen.dart:152` |
| 5.5 `Flexible` | `lib/features/messages/widgets/message_bubble.dart:101` |
| 5.7 / 5.8 `Stack` + `Positioned` | `lib/features/listings/listing_detail_screen.dart:36` |
| 6.2 `FloatingActionButton` | `lib/features/moderation/moderation_categories_screen.dart:119` |
| 6.3 `Card` | `lib/features/messages/chat_screen.dart` (`_ListingSummary`) |
| 6.5 `Theme` | `lib/core/theme/app_theme.dart:54` |

## Chapitre 3 – Interaction, forms, lists, setState

| Course section | In 9ach! |
|---|---|
| 1.2 Buttons, 1.3 `onPressed` | `ElevatedButton` `lib/features/auth/university_picker_screen.dart:73`; `IconButton` `lib/features/auth/register_screen.dart:141` |
| 1.4 `onChanged` | `lib/features/auth/register_screen.dart:168` |
| 2.3 keyboard types, 2.4 password field | `lib/features/auth/login_screen.dart:91`; `obscureText` in `auth_widgets.dart:251` |
| 2.6 `TextEditingController` + `dispose()` | `lib/features/messages/chat_screen.dart:63` |
| 3.2–3.5 `Form` + `TextFormField` + `validator` + `GlobalKey<FormState>` | 9 forms: login `login_screen.dart:20`, register, reset password, sell `create_listing_screen.dart:29`, edit listing, offer `make_offer_sheet.dart:18`, report, review, edit profile `edit_profile_screen.dart:17`. Shared validators: `lib/core/utils/validators.dart` |
| 4.1–4.3 `ListView`, `ListTile`, `ListView.builder` | `lib/features/messages/messages_screen.dart:40`, `university_picker_screen.dart:90` |
| 5.3 `setState()` | `lib/features/messages/chat_screen.dart:108` (sending spinner) |

`TextField` without a `Form` is kept only where there is nothing to validate: the chat box, the search bar, and two one-field dialogs.

## Chapitre 4 – Navigation and state

| Course section | In 9ach! |
|---|---|
| 2.1 `Navigator.push` + `MaterialPageRoute` | written once in `go()` `lib/core/navigation/app_navigation.dart:6` (it *is* `Navigator.push(context, MaterialPageRoute(...))`), and written out in full in `register_screen.dart:42` |
| 2.3 `Navigator.pop()` | back buttons; dialogs |
| 3.1 / 3.2 data through the constructor | `ChatScreen(listing: …, otherUser: …)`, `ListingDetailScreen(item: …)` |
| 3.3 return a value: `await Navigator.push<T>` + `Navigator.pop(context, value)` + `context.mounted` | university picker → `register_screen.dart:42` and `edit_profile_screen.dart:50`; edit listing → `edit_listing_screen.dart:68` (`pop(context, true)`) read by `my_listings_screen.dart`; delete-account dialog returns the password `settings_screen.dart` |
| 5 `setState()` for local state | every `StatefulWidget` (forms, chat, picker) |
| 7 Provider ("partage de l’état entre plusieurs widgets") | `ChangeNotifierProvider` `lib/main.dart:19`; `AppController` `lib/state/app_controller.dart` shares listings, favorites, conversations, offers, notifications; read with `context.watch<AppController>()` |

The chapter only *names* Provider (§7: "il suffit de comprendre le rôle"). We use it because 5 screens share the same data (badges, notifications, offers). Without it, each screen would open its own Firestore listener.

## Chapitre 5 – API, JSON, FutureBuilder, errors

| Course section | In 9ach! |
|---|---|
| 3.1–3.5 `http` package, `Uri.parse`, `http.get`, `statusCode == 200`, `jsonDecode` | `lib/data/university_api.dart:14-35` (GET of the Tunisian universities, public REST API) |
| 4 model class + `factory X.fromJson(Map)` | `University.fromJson` `lib/models/university.dart:19`; `Listing.fromJson` / `toJson` `lib/models/listing.dart:48,75`; also `ChatThread`, `ChatMessage`, `Offer`, `ModerationReport`, `AccountAccess` – all `fromJson` |
| 5.1 a separate fetch function | all data functions are in `lib/data/` (none in the widgets) |
| 5.2 `FutureBuilder` (loading / error / empty / data) | `university_picker_screen.dart:45`, `edit_profile_screen.dart:98` |
| 6 CRUD (POST / GET / PUT / DELETE) | Done through Firebase, which is our server (see below): Create `listings.dart:92` (`add`), Read `watchActiveListings` `listings.dart:12`, Update `updateListing` `listings.dart:99`, Delete `deleteListing` `listings.dart:152` |
| 7.2 `try / catch` | `lib/data/chat.dart`, `lib/data/auth.dart:73` … every write |
| 7.3 Loading / Success / Error | every `FutureBuilder` / `StreamBuilder` (spinner, data, error text) |
| 7.4 « Réessayer » with `setState(() => future = …)` | `reloadUniversities()` `university_picker_screen.dart:35`; edit profile `_loading = _load()` |
| 7.5 rule 1: API logic outside the widget | `lib/data/*.dart` only |
| 7.5 rule 2: Dart models | `lib/models/` |
| 7.5 rule 6: no secrets in code | Firebase config file not tracked by Git (`docs/TEAM_ACCESS.md`) |
| 7.5 rule 7: no request at every rebuild | futures/streams are created once in `initState` / `late final` fields (e.g. `chat_screen.dart:45`), or kept in `AppController` |
| Remark: INTERNET permission | `android/app/src/main/AndroidManifest.xml:2`, plus `network_security_config.xml` allowing plain `http` only for the universities API |

### Why Firebase instead of our own REST API (likely question)

Chapter 5 Fig. 1 is *Flutter → server → database*. Firebase **is** that server and database: the
Firestore SDK sends HTTPS requests to Google's servers and gets JSON-like maps back, which we turn
into Dart objects with `fromJson`. The CRUD of §6 maps directly:

| HTTP (course) | Firestore (9ach!) |
|---|---|
| `http.post` | `collection(...).add(...)` |
| `http.get` | `doc(...).get()` / `snapshots()` |
| `http.put` | `doc(...).update(...)` |
| `http.delete` | `doc(...).delete()` |
| status code ≠ 200 | `FirebaseException` with `error.code` (e.g. `permission-denied`) |

The `http` package itself is shown with the universities API, exactly like the course
(`fetchUsers()` → `fetchUniversities()`).

`StreamBuilder` (live data: chat, feed) is the same idea as `FutureBuilder`, with the same
loading / error / data states, but it rebuilds every time the data changes on the server.

## Project structure (where to find each action)

```text
lib/
  main.dart, app.dart        start the app (runApp, MaterialApp, Provider)
  core/                      shared tools: Firestore database, navigation, theme, validators
  data/                      ALL calls to Firebase / the REST API – one file per collection
                             (listings, offers, chat, favorites, reviews, reports, profile…)
  models/                    Dart classes with fromJson (Listing, Offer, ChatThread…)
  services/                  pure rules without UI (offer/listing status rules, search)
  state/app_controller.dart  shared state (Provider)
  shared/widgets/            widgets used by several screens (cards, buttons, avatar…)
  features/<action>/         one folder per part of the app, named after what the user does:
    auth/          login, register, reset password, choose university
    home/          Explorer tab
    listings/      see a listing, create, edit, my listings
    offers/        make an offer, offers received
    messages/      conversations list, chat
    activity/      Activité tab
    profile/       profile page, edit profile
    settings/      settings, delete account
    favorites/, notifications/, search/, reviews/, reports/, moderation/
    onboarding/, splash/, shell/ (bottom bar), account/ (suspended account)
test/                        same folders as lib/; test/support/ holds the sample data for tests
```
