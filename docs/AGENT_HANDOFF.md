# 9ach! — agent handoff

## Purpose and working agreement

9ach! is a French-language student-to-student campus marketplace. The current
priority is a credible Android demo backed by Firebase, not a visual-only mock.
Keep user-facing copy predominantly French. Preserve the existing Firebase
project and named Firestore database; do not recreate, reseed, or reset either
without an explicit request.

Repository root:

```text
C:\Users\IDEPADPRO\OneDrive\Desktop\work\9ach\9ach_mobile-main\9ach_mobile-main
```

There is no Git repository in this workspace. Treat all existing changes as
user-owned. Never expose or commit service-account files, passwords, Firebase
tokens, or demo credentials.

## Runtime and Firebase

- Flutter/Dart with Material 3 and Provider.
- Firebase project: `nineach-dev`.
- Required Firestore database: **`nineeach26`**, not `(default)`.
- `lib/core/firebase/firebase_services.dart` is the sole named-database entry
  point. It uses `FirebaseFirestore.instanceFor(... databaseId: 'nineeach26')`.
- `firebase.json` and `.firebaserc` deploy rules/indexes to this project and
  database.
- Email/Password authentication is enabled.
- Firebase Storage, Cloud Functions and FCM are **not enabled**. Do not add
  client-side privileged credentials or claim that image upload/push works.

Deploy the current rules only with:

```powershell
firebase deploy --only firestore:nineeach26:rules
```

## Existing demo data

The data was seeded by `tools/catalog-seed` from a local CSV source. The result
is intentionally synthetic:

- 180 active French listings with image URLs validated by the seed script.
- 12 fictional Tunisian publisher profiles that are real Firebase Auth users.
- 180 synthetic French reviews.
- A normal Firebase Auth demo account.

The seed source and process are documented in
[CATALOG_SEED_SPEC.md](CATALOG_SEED_SPEC.md). Gmail-formatted seed identities
are test-only strings; never describe them as real mailboxes and never send
mail to them. The seed script and its service-account configuration must not be
run unless the user asks for a data mutation.

## Delivered backend and app behaviour

### Authentication and profiles

- `FirebaseAuthRepository` (`lib/data/auth_repository.dart`) performs
  email/password sign-in, registration, reset requests and sign-out.
- Registration atomically creates private `users/{uid}` and public
  `publicProfiles/{uid}` records.
- Login, registration, profile streaming and sign-out are real Firebase flows.
- Password-reset screen remains a presentation confirmation; it needs a future
  product decision if actual e-mail delivery is desired for demo identities.

### Catalogue and listings

- `FirebaseMarketplaceRepository` maps Firestore listings to the existing
  `Listing` model.
- `AppController.startFirestoreCatalogStream()` watches only listings whose
  status is `active`. The feed therefore removes an item as soon as its status
  changes to `reserved` or `sold`.
- `CreateListingScreen` writes a seller-owned Firestore listing.
- `MyListingsScreen` queries all listings owned by the signed-in seller, so it
  can show active, reserved, sold and draft records.
- Because Storage is unavailable, listing creation currently uses app assets /
  existing image URLs rather than device uploads.

### Offers and activity

- `MarketplaceWriteRepository` creates a pending offer with a durable listing
  title snapshot, buyer/seller IDs, amount, optional message and timestamps.
- Only the seller can accept or refuse. Accepting sets that listing to
  `reserved`; it is intentionally removed from Explore, but remains visible in
  the seller's own listings and activity.
- `ActivityScreen` is the second primary bottom-navigation destination. It
  replaced the former bottom-bar Favorites destination; Favorites remain
  reachable from Profile.
- Activity lists sent and received offers and links to `IncomingOffersScreen`
  and `MyListingsScreen`.

### User feedback

`lib/shared/widgets/action_feedback.dart` centralizes floating snackbars:

- green with a check icon for confirmed actions;
- red with an error icon for failures;
- text and icon communicate the state; colour is not the only signal.

It is wired to sign-in/register errors, listing publication, offer send,
offer response and reviews.

### Real-time chat — current first slice

Chat is no longer only local when Firebase Authentication is available.

- `FirebaseChatRepository` creates deterministic conversation IDs from listing
  ID plus the two UIDs. This prevents duplicate conversations for the same
  buyer, seller and listing.
- Each conversation has a `messages` subcollection. Text messages are real
  Firestore documents and both participants receive stream updates.
- `MessagesScreen` and `ChatScreen` choose the Firebase implementation for an
  authenticated Firebase session. They retain the old local implementation only
  as a fallback for isolated widget tests where Firebase has not been
  initialised.
- `FirebaseChatScreen` implements the emerald chat surface: fixed seller
  header, listing summary, grouped bubbles, date separators, safety notice,
  quick replies, loading/empty/error states, a 2,000-character composer and
  progress feedback while sending.
- The attachment sheet exposes photo, gallery and offer actions. Photo/gallery
  intentionally explain that secure Firebase Storage setup is pending; only the
  offer action is active today.
- `google_fonts` was added and `AppTheme` uses Plus Jakarta Sans. Core tokens
  now follow the supplied emerald brief.

### Institutions, study level and bio (Dec 2026)

- `lib/data/tunisian_institutions.dart` is the curated catalogue (13 public
  universities, the ISET network, 16 public schools, 10 private
  institutions). Its `name` strings are stored verbatim; never rename one.
- `UniversityPickerScreen` searches that catalogue (accent-insensitive, by
  name, acronym or city), groups Public/Privé, supports `allowAll` (Home
  filter, returns '') and `allowCustom` (manual entry).
- Edit profile saves a `PublicProfileInput`: optional `studyLevel` (from
  `studyLevels`) and optional public `bio` (≤ 80 chars) in `publicProfiles`.
- Listings carry `sellerSchool`; Home filters by **exact** match on it via
  `AppController.institutionFilter` ('' = all). Listings published before
  this change have no `sellerSchool` and only appear under "Tous".
- `firestore.rules` accepts these new optional fields; they must be deployed
  before the app writes them, or profile saves will be denied.
- `fetchUniversities()` (REST, Chapitre 5) is kept and tested but the app no
  longer calls it.

### Specification gap closing (11 Dec 2026)

- **Profile**: photo (camera/gallery → Cloudinary, `publicProfiles.photoUrl`)
  and optional Tunisian phone (`publicProfiles.phone`, stored as
  `+216 22 123 456`, see `normalizeTunisianPhone`). The public "À propos" tab
  shows the phone with a copy button. `updateMyProfile` always writes both
  fields, so the rules below must be live.
- **Listings**: 1–5 photos (`imageUrls`, cover = `imageUrl` = first) via
  `ListingPhotosEditor`; drafts (`status: 'draft'`, « Enregistrer en
  brouillon », « Publier maintenant » via `publishDraft`); a lower price on
  edit stores `previousPriceTnd`.
- **Listing detail**: swipeable gallery with counter/dots and full-screen
  zoom, rating computed from reviews, publication date, seller institution.
- **Ratings ("avis")**: `AppController.sellerRatings` is computed from the
  `reviews` collection (`sellerRatingsFrom`); `enrichSeller` applies it plus
  the profile's institution and photo to every listing. The stored
  `ratingAverage` fields of the seed are no longer the source.
- **Search/filters**: keywords match title, description, category, seller and
  brand (every word must match); suggestions; sheet with sort, price range,
  condition and institution (`SearchFilters`, `ListingSort`).
- **Home**: pull-to-refresh (`AppController.refreshCatalog`).
- **Mes annonces**: tabs Actives / Vendues / Brouillons.
- **Notifications**: price drops on favourites and new reviews join offers and
  messages; `MarketplaceShell` shows an in-app banner with « Voir » for new
  ones.
- **Admin space** (`ModerationScreen`, moderators only, entry in Activité):
  dashboard (stats, report reasons, listings per category), reports
  (open + history, confirm dialogs, view listing/profile), every listing
  (search, status filter, remove → `removeListingAsModerator` also resolves
  its open reports), every account (`users` list rule, search, filters,
  suspend/reactivate, remove all listings). Moderators and oneself cannot be
  suspended from the UI.
- **Rules**: `publicProfiles` accept `photoUrl`/`phone`; listings accept
  `imageUrls` (1–5), `previousPriceTnd`, `status: 'draft'` on create and the
  draft → active publication date; moderators may `list` `users`.

## Firestore data contract

```text
users/{uid}                         private owner profile
publicProfiles/{uid}                public owner profile
categories/{categoryId}             seed-only category metadata
listings/{listingId}                seller-owned listing
offers/{offerId}                    buyer-created offer
reviews/{reviewId}                  read-only synthetic seed review
conversations/{conversationId}      listing snapshot + two participant IDs
conversations/{id}/messages/{id}    immutable participant text message
```

Conversation document fields currently include `listingId`, title, price,
image URL, buyer/seller IDs and names, `participantIds`, last-message summary,
and timestamps. Message documents include `senderId`, `recipientId`, `type`,
`text`, `createdAt` and a client timestamp for optimistic ordering. The current
app implements **text only**.

## Security rules in force

`firestore.rules` is deny-by-default. Important constraints:

- Private profile reads/updates are self-only.
- Public profiles and listings are readable only after sign-in; listing writes
  are seller-owned and content/status constrained.
- Buyers can create offers only for an active listing owned by another user;
  offers are immutable except for seller `pending → accepted/refused` status.
- Conversation creation validates the buyer, seller, listing title, price and
  image snapshot against the actual listing.
- Only participants can read a conversation or its messages.
- A message must name the authenticated user as its sender and the other
  participant as recipient. Existing messages cannot be edited or deleted by
  the client.
- Conversation updates are limited to the last-message summary fields and must
  be made by a participant.

Do not loosen rules merely to make a UI work. Use a server-side design if a
future requirement needs privileged moderation, push notification dispatch,
image transformation or message deletion.

## Design direction currently committed

The supplied chat brief is the visual authority for messaging:

- canvas `#F6F8F7`, white surfaces, emerald `#0E9F6E`, pressed emerald
  `#047857`, mint `#E7F6EF`, border `#E4EBE8`;
- Plus Jakarta Sans;
- operating UI: compact and familiar, never a decorative redesign;
- French copy, 44px minimum icon targets, 18px chat/listing radii and a 24px
  composer radius;
- action feedback is semantic and accessible.

Do not replace the standard bottom navigation with an undiscoverable radial
wheel without a separately tested prototype. The user expressed interest in a
one-week experiment, but no circular navigation has been implemented yet.

## Important files

```text
lib/core/firebase/firebase_services.dart               named Firestore DB
lib/data/auth_repository.dart                          Firebase auth/profile writes
lib/data/firebase_marketplace_repository.dart          active catalogue mapping/stream
lib/data/marketplace_write_repository.dart             listing + offer writes
lib/state/app_controller.dart                          active catalogue stream
lib/features/activity/activity_screen.dart             offers/activity destination
lib/features/profile/my_listings_screen.dart           seller listing statuses
lib/features/profile/incoming_offers_screen.dart       seller accept/refuse UI
lib/data/firebase_chat_repository.dart                 Firestore chat contract
lib/features/messages/firebase_chat_screen.dart        real-time chat UI
lib/features/messages/messages_screen.dart             Firebase conversation list/fallback
lib/features/messages/chat_screen.dart                 Firebase chat/fallback switch
lib/features/messages/widgets/chat_composer.dart       premium composer
lib/shared/widgets/action_feedback.dart                success/error/info feedback
lib/core/theme/app_theme.dart                          design tokens and font
firestore.rules                                        deployed access control
firestore.indexes.json                                 listing/offer indexes
tools/catalog-seed/                                    controlled synthetic data importer
```

## Verification status

The most recent verified state after the chat slice:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

- Static analysis: no issues.
- Tests: 37 passed, including synthetic conversation-ID and chat-text boundary
  tests in `test/features/messages/chat_contract_test.dart`.
- Debug APK was built at:
  `build/app/outputs/flutter-apk/app-debug.apk`.
- Firestore rules compiled and were deployed to `nineeach26`.

Recommended manual two-account check:

1. Sign in as a buyer and open a currently active listing owned by another
   account.
2. Open chat and send text.
3. Sign in as the seller; the thread must appear in Messages and permit reply.
4. Verify a third account cannot read either thread or messages.
5. Submit and accept an offer on another active listing; confirm it leaves the
   Explore feed and remains visible in seller activity.

## Work intentionally remaining

Do not mark these as delivered:

1. Enable Firebase Storage/Blaze, then add secure image picking, upload,
   compression, progress/cancel/retry, and Storage rules.
2. Cloud Functions/FCM notification dispatch. Keep server credentials off the
   client.
3. Chat image messages, reply threads, deletion/reporting/moderation, read
   receipts, unread counts, pagination and offline queue/retry.
4. Live listing status lookup inside historic conversations, rather than the
   current listing snapshot.
5. Authentication reset e-mail delivery policy for demo identities.
6. Prototype and user-test the requested optional circular navigation without
   replacing accessible standard navigation prematurely.
7. Broader UX redesign outside the delivered activity/chat surfaces.

## Documentation caveat

`FRONTEND_SCOPE.md` predates Firebase integration and says the app is entirely
mock-backed; that is no longer true. `MARKETPLACE_WORKFLOWS_SPEC.md` is a useful
target-state description but needs a future refresh to record the delivered
chat slice precisely. This handoff is the current implementation reference.
