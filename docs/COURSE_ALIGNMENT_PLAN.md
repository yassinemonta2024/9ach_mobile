# Blueprint – aligning 9ach! with the course (Chapters 2–5)

Course: *Développement Mobile avec Flutter*, LI3 ESSTHS, Ben Khlifa Hamza.
Status: **done on branch `course-alignment`** (all 6 changes; `flutter analyze` clean, 68 tests pass).
One deviation: `fromJson`/`toJson` were added to `Listing` (the model read from the database) but not to the
local `Offer` / `UserProfile` classes, because nothing reads those from JSON – it would be unused code.

## 1. Where the project stands today

| Chapter | What the teacher teaches | What 9ach! does now | Status |
|---|---|---|---|
| 2 – Widgets | Stateless/Stateful, MaterialApp, Scaffold, Row/Column/Stack, Card, Theme | All used throughout `lib/features/` and `lib/core/theme/` | ✅ Follows |
| 3 – Buttons, inputs | ElevatedButton, IconButton, onPressed/onTap, TextField, TextEditingController + `dispose()` | Used everywhere, controllers are disposed | ✅ Follows |
| 3 – Forms | `Form` + `TextFormField` + `validator` + `GlobalKey<FormState>` | Only the 3 auth screens. Sell, edit listing, offer, report, review and profile forms use plain `TextField` with manual `if` checks | ⚠️ Partly |
| 3 – Lists | ListView, ListTile, ListView.builder | Used (feed, chats, offers…) | ✅ Follows |
| 4 – Navigation | `Navigator.push` + `MaterialPageRoute`, `Navigator.pop`, data through the constructor | Uses a helper `go()` that wraps exactly `Navigator.push(MaterialPageRoute)`; data passed by constructor (e.g. `ListingDetailScreen(item: …)`) | ✅ Follows (hidden behind a helper) |
| 4 – Return a value | `await Navigator.push(...)` + `Navigator.pop(context, value)` | Never used | ❌ Missing |
| 4 – State | `setState()` locally; Provider/Riverpod/Bloc named as advanced | `setState` in 19 files + Provider (`AppController`) for shared data | ✅ Follows (Provider is in the course list) |
| 5 – REST API | `http` package, GET/POST/PUT/DELETE, `statusCode`, `jsonDecode`/`jsonEncode` | **No `http` package.** All data goes through the Firebase SDK | ❌ Missing |
| 5 – Models | `class X` + `factory X.fromJson(Map)` | `Listing`, `Offer`, `UserProfile` have no `fromJson`; a free function `listingFromFirestore()` is used instead. Some classes have `fromFirestore` | ⚠️ Partly |
| 5 – FutureBuilder | `FutureBuilder`, future created in `initState`, loading / error / empty / data | No `FutureBuilder` (uses `StreamBuilder` for live data – same idea) | ⚠️ Partly |
| 5 – Errors | `try/catch`, loading / success / error states, « Réessayer » button, INTERNET permission | try/catch in 21 files, error snackbars, INTERNET permission present; no retry button | ⚠️ Partly |

**Verdict:** the UI part (Ch. 2–4) follows the course. The gaps are **forms validation (Ch. 3)**,
**returning a value with `pop` (Ch. 4)** and above all **Ch. 5: no REST / `http` / `fromJson` / `FutureBuilder`**.

## 2. What will NOT change, and why

- **Firebase stays.** The course's architecture (Ch. 5, Fig. 1) is *Flutter → server → database*.
  Firebase *is* that server + database. Replacing it with our own REST backend would mean rewriting the
  data layer, writing and hosting an API, and redoing login and security – weeks of work for the
  team, with high risk. Instead we **add** a real REST feature next to it (change 3).
- **Provider stays.** The course lists it (Ch. 4 §7) as the solution when several screens share data.
- **StreamBuilder stays** for live data (chat, feed). It is the "live" version of `FutureBuilder`.

## 3. Planned changes

### Change 1 – Forms with validation (Ch. 3 §3)
Turn these forms into `Form` + `TextFormField` + `validator` + `GlobalKey<FormState>`:

| Screen | File | Fields to validate |
|---|---|---|
| Sell (create listing) | `lib/features/sell/create_listing_screen.dart` | title required, price > 0, description length |
| Edit listing | `lib/features/profile/edit_listing_screen.dart` | same as above |
| Make an offer | `lib/features/listing/widgets/offer_sheet.dart` | amount > 0 and a valid number |
| Report | `lib/features/report/report_screen.dart` | reason required |
| Review | `lib/features/reviews/review_screen.dart` | rating 1–5, comment length |

Pattern (same as the course):
```dart
final _formKey = GlobalKey<FormState>();
Form(key: _formKey, child: TextFormField(controller: price, validator: (v) {
  final n = double.tryParse(v ?? '');
  return (n == null || n <= 0) ? 'Prix invalide' : null;
}));
// on submit:
if (!_formKey.currentState!.validate()) return;
```
The search bar and chat composer stay `TextField` (they are not forms).

### Change 2 – Dart models with `fromJson` / `toJson` (Ch. 5 §4)
In `lib/models/marketplace_models.dart` add `factory Listing.fromJson(Map<String, dynamic>)` and
`Map<String, dynamic> toJson()`, same for `Offer` and `UserProfile`.
Repositories then call `Listing.fromJson(doc.data())` instead of `listingFromFirestore(...)`
(`lib/data/firebase_marketplace_repository.dart`, `marketplace_write_repository.dart`).
Behaviour does not change; the code just follows the course pattern.

### Change 3 – A real REST API call with `http` (Ch. 5 §3, §5, §7)
New feature: **choose your university from a list loaded from a public REST API** at registration
(today it is a free-text field).

- API: `GET http://universities.hipolabs.com/search?country=Tunisia` (tested: HTTP 200, JSON list of 19 universities).
- `flutter pub add http`
- New `lib/models/university.dart` – `class University` + `factory University.fromJson`.
- New `lib/data/university_api.dart` – `fetchUniversities()`: `Uri.parse` → `http.get` →
  check `statusCode == 200` → `jsonDecode` → `.map(University.fromJson)`; `try/catch`, throws on error.
- New widget `lib/features/auth/widgets/university_picker.dart` – `StatefulWidget`, future created once
  in `initState`, `FutureBuilder` with the 4 cases of the course (loading spinner / error + **Réessayer**
  button using `setState` / empty / list).
- Used in `lib/features/auth/register_screen.dart` (the school field).
- If the API is down, the user can still type the school by hand (fallback).
- ⚠️ This API is **HTTP, not HTTPS**. Android blocks HTTP by default, so we add a network security config
  that allows **only this domain** (`android/app/src/main/res/xml/network_security_config.xml`).
  *Alternative, if you prefer HTTPS only:* call the **Firestore REST API** (`https://firestore.googleapis.com/v1/...`)
  for the categories list – same course concepts, but the JSON is more complex.

### Change 4 – Return a value with `Navigator.pop` (Ch. 4 §3.3)
- `EditListingScreen` returns `true` with `Navigator.pop(context, true)` after saving.
- `MyListingsScreen` does `final saved = await Navigator.push<bool>(...)`, checks `context.mounted`,
  and shows « Annonce mise à jour » in a SnackBar – exactly the course example.

### Change 5 – Make navigation visibly match the course (Ch. 4 §2)
`go()` in `lib/core/navigation/app_navigation.dart` already is `Navigator.push(context, MaterialPageRoute(...))`.
No behaviour change: only add a comment linking it to the course, and use `Navigator.push` written out
in the new code of changes 3–4 so the pattern is visible.

### Change 6 – Documentation
Add a "Course mapping" page to `docs/PROJECT_GUIDE.pdf`: for each chapter, the concept and the file where
it is used – useful for the presentation to the teacher.

## 4. Order, size and checks

| # | Change | Size | Risk |
|---|---|---|---|
| 1 | Forms + validators (5 screens) | Medium | Low |
| 2 | fromJson / toJson | Small | Low (tests cover mapping) |
| 3 | University REST API + FutureBuilder | Medium | Low (fallback if API down) |
| 4 | pop with value | Small | Very low |
| 5 | Navigation comment | Tiny | None |
| 6 | Guide update | Small | None |

After each change: `flutter analyze` + `flutter test`, then a manual check on the device.
Work on a separate Git branch (e.g. `course-alignment`) and open a pull request so your teammate
can review before it reaches `main`, because the repository is shared.
