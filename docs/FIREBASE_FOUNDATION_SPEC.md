# Firebase backend foundation

## Objective

Connect the existing Flutter client to Firebase without changing the marketplace
UI yet. This first slice makes Firebase initialise on Android and web, establishes
the repository boundary for authentication and user profiles, and deploys deny-by-
default Firestore rules before application data is stored.

The Firebase project is `nineach-dev`. Android and web are the supported platforms
for this phase. Cloud Storage, Cloud Messaging, and Cloud Functions are deferred:
Storage needs an approved Blaze billing plan, while the other two services are not
needed to prove the core authentication/profile slice.

## Scope and success criteria

- Firebase initialises before `runApp` on Android and web.
- Email/password authentication is accessed only through an `AuthRepository`
  interface, never from widgets.
- A successfully registered user has one `users/{uid}` profile document.
- The client cannot assign roles, change account status, or write rating fields.
- Firestore rules default to denied access and allow only the authenticated owner
  to read and edit their permitted profile fields.
- Existing mock marketplace screens and tests continue to work until their
  individual Firebase replacements are implemented.

## Data contract

### `users/{uid}`

Client-created registration fields:

```text
displayName: string (2..80 characters)
school: string (2..120 characters)
field: string (2..120 characters)
createdAt: server timestamp
updatedAt: server timestamp
```

Server-managed or future-only fields (the client must not create or change):

```text
role, status, photoUrl, phone, location, ratingAverage, ratingCount
```

`uid` is the Firebase Auth UID and is the Firestore document ID. Authentication
email and password remain in Firebase Authentication, never in Firestore.

## Project structure

```text
lib/core/firebase/       Firebase initialisation and repository contracts
lib/features/auth/       Screen adapters only; no direct Firebase calls
test/core/firebase/      Contract/validation unit tests using synthetic data
firestore.rules          Deployed Firestore access-control rules
firestore.indexes.json   Explicit database indexes as needed by later queries
firebase.json            Firebase CLI deployment configuration
```

## Commands

```powershell
flutter pub get
flutter analyze
flutter test
firebase deploy --only firestore:nineeach26:rules
```

## Testing strategy

- Unit test validation and model mapping with synthetic profiles.
- Keep SDK calls behind a repository so unit tests do not need a live account.
- Use the Firebase Emulator Suite for Firestore-rule integration tests before
  enabling any listing or message collection.
- Manually verify registration, sign-in, session restoration, and logout on an
  Android emulator or device after this slice.

## Security boundaries

Always:

- Validate input before invoking Firebase.
- Use Firebase Auth UID as the ownership boundary.
- Deploy Firestore rules before app writes are enabled.
- Keep passwords, service-account keys, and FCM server credentials out of source.

Ask first:

- Enforcing a university-email domain or allowlist.
- Enabling Firebase Storage / Blaze billing.
- Adding Cloud Functions, FCM, custom claims, or a custom database.

Never:

- Trust a client-controlled `role`, `status`, seller ID, or rating.
- Use Firestore test-mode rules for the app.
- Put passwords or Firebase Admin credentials in Firestore or Flutter code.

## Open decisions

1. The application uses the existing named Firestore database `nineeach26`.
   All repositories and rules deployment must target this ID explicitly.
2. Registration accepts all valid email addresses for the course demo.
3. Email/Password is enabled in Firebase Authentication.
