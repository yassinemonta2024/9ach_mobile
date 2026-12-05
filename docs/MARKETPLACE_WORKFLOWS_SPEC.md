# Spec: Firebase marketplace workflows

## Objective

Replace the remaining local demo behaviours with authenticated Firestore
workflows. A registered user can sign in, see their own profile and listings,
publish an item, make an offer, accept or refuse offers made on their own item,
and exchange real-time messages with the other participant. All visible copy is
French.

## Current diagnosis

The previous UI used `MockMarketplaceRepository` for profiles, listings,
conversations and offers. Firestore was therefore never consulted for these
actions. The prior rules also correctly denied client writes to listings,
offers and messages, so a production-looking UI could not persist an action.

## Data contract

```text
users/{uid}                         private editable profile
publicProfiles/{uid}                public profile, maintained by its owner
listings/{listingId}                seller-owned listing
offers/{offerId}                    buyer-created offer for one listing
conversations/{conversationId}      two participant UIDs and listing ID
conversations/{id}/messages/{id}    participant-created message
```

`listings` stores `sellerId`, a presentation-safe seller snapshot, title,
description, category, condition, priceTnd, imageUrl, status, publishedAt and
updatedAt. An offer stores listingId, sellerId, buyerId, amount, message,
status, createdAt and updatedAt. The seller can only update an offer's status
from `pending` to `accepted` or `refused`; accepting reserves the listing.

## Authentication and profile contract

- The application root reacts to Firebase Auth state; there is no mock-login
  bypass.
- Registration creates both `users/{uid}` and `publicProfiles/{uid}`.
- The Profile tab reads the signed-in user's documents and their listings.
- Sign out returns to the login page. A user may sign in again without
  reinstalling or restarting the app.

## Security boundaries

- A user may only edit their own private/public profile and their own listings.
- A buyer may create offers only for another user's active listing.
- Only the offer's seller may accept or refuse it.
- Only conversation participants can read or create their messages.
- Server timestamps are required for created/updated fields. Client-supplied
  owner IDs, statuses, text length and monetary values are rule-validated.
- No password, Firebase Admin credential or unverified e-mail is written to
  Firestore.

## Photo limitation

Firebase Storage is not enabled because it requires the Blaze plan. Until that
is explicitly enabled, the create-listing flow accepts a validated HTTPS image
URL or uses a clear image placeholder. It does not pretend to upload a phone
photo.

## Delivery sequence

1. Auth gate, real registration, sign out and dynamic current profile.
2. Listing repository and seller's listing management; Firestore rules and
   indexes deployed.
3. Offer creation plus seller acceptance/refusal in real time.
4. Participant-only conversations and real-time messages.
5. Device verification using two seeded Firebase accounts and a new APK.

## Acceptance criteria

- Switching from a buyer account to Mariem's account refreshes the visible
  profile and shows Mariem's published listings.
- A buyer's offer persists, appears for the seller, and can be accepted or
  refused only by that seller.
- An accepted offer reserves the associated listing.
- A sent message appears for both authenticated participants without relying on
  mock conversations.
- Logging out returns to login; a new sign-in refreshes current-user data.
- Firestore rules reject any cross-user write attempt.

## Verification

```powershell
flutter test
flutter analyze
firebase deploy --only firestore:nineeach26:rules,firestore:nineeach26:indexes
flutter build apk --debug
```
