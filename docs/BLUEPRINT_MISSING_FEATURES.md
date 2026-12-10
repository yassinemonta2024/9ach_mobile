# Blueprint – missing features and simplification

Branch: `course-alignment` · Date: 2026-12-10
Style rule: plain Firebase functions in `lib/data/` (no repository classes),
`StreamBuilder` / `FutureBuilder` / `setState` / Provider as in the course.

Legend: ✅ done in this pass · 🔜 planned next · ⛔ blocked (needs a Firebase plan change)

---

## 1. Messaging – what was broken and what was done

### 1.1 Bugs found

| # | Problem | Why it happened | Status |
|---|---|---|---|
| 1 | **The first message to a seller always failed** (nothing was sent) | `sendChatMessage` read the conversation before writing it. When it does not exist yet, the rule `request.auth.uid in resource.data.participantIds` reads a `null` document → **permission denied**. | ✅ Rule fixed (`resource == null` allowed for `get`) + code uses a simple `get()` then a `WriteBatch` |
| 2 | The error was **silent** – the spinner stopped and nothing was shown | The screen only caught `AuthException`, but Firestore throws `FirebaseException` | ✅ `sendChatMessage` turns Firebase errors into a French message shown in a red snackbar |
| 3 | Opening a chat from a listing **did not show old messages** | The screen only listened to messages when it came from the Messages tab (`thread != null`) | ✅ The screen checks `conversationExists()` on open, then listens |
| 4 | After 30 messages, **new messages never appeared** | Query was `orderBy(createdAt) ascending + limit(30)` = the 30 *oldest* | ✅ `descending: true, limit(50)` = the 50 newest |
| 5 | The list started at the top; new messages were off-screen | Normal `ListView` | ✅ `ListView(reverse: true)` – always shows the newest |
| 6 | A just-sent message showed as "1970" for a moment | `createdAt` is a server timestamp, `null` until the server answers | ✅ Falls back to `clientCreatedAt` |
| 7 | Opening a chat from Messages as the **seller** built a fake listing whose "seller" was the buyer | `_listingFromThread` used `otherUser` as seller | ✅ `ChatThread.listing` now keeps the real seller |
| 8 | Seller card showed "Écrire au vendeur" on **my own** listing | Compared with `MockData.me.id` instead of the logged-in user | ✅ uses `app.currentUserId` |
| 9 | Messages tab badge showed a **fake "2 unread"** | Came from mock data in `AppController` | ✅ removed (real unread count is planned, see 1.3) |
| 10 | "Signaler", "Sourdine", photo and camera buttons only showed "bientôt disponible" | Placeholders | ✅ "Signaler" opens the real `ReportScreen`; fake buttons removed; the composer button now opens the offer sheet |

### 1.2 Simplification done

There were **two chat systems** side by side: a fake one in memory
(`AppController` + `MockData`) used only by tests, and the Firebase one.
Each screen started with `try { if (FirebaseAuth...) return Firebase... } catch { return Legacy... }`.

| Before | After |
|---|---|
| `chat_screen.dart` (fake chat + switch) + `firebase_chat_screen.dart` (626 lines) + `chat_listing_banner.dart` | one `chat_screen.dart` |
| `messages_screen.dart` with 2 lists and 2 tile widgets | one `StreamBuilder` + one `ListTile` |
| `Conversation`, `ChatMessage` (fake) and `FirestoreChatMessage` models | `ChatThread` + `ChatMessage` (both `fromFirestore`) |
| `AppController`: 9 chat methods (`messagesIn`, `unreadIn`, `sendMessage`…) | none – chat data lives in `lib/data/chat.dart` |
| `sendChatMessage`: transaction + nested ternaries | read once → `WriteBatch` (all or nothing) |
| Two `StreamBuilder`s on the same stream, re-created at every `setState` | one stream created once in the `State` |
| Chat code total: **~2,030 lines** | **~1,090 lines** |

Overall diff: 17 files, +506 / −1,706 lines. `flutter analyze`: no issues. `flutter test`: 54 pass.
The tests of the fake chat were removed (that code no longer exists); a test checks the logged-out Messages screen.

### 1.3 Messaging – second pass (done)

| Feature | How | Status |
|---|---|---|
| Unread count + Messages tab badge | `lastReadAt.{uid}` on the conversation, written by `markConversationRead()` when a new message from the other person arrives. `ChatThread.isUnreadFor()`; badge = `AppController.unreadMessages` | ✅ |
| "Seen" ticks | ✓ sent, ✓✓ green when the other person opened the chat after the message | ✅ |
| Load older messages | "Voir les messages précédents" raises the limit by 50 | ✅ |
| Live listing status in chat | `watchListing()` – shows Réservé / Vendu / Annonce supprimée | ✅ |
| Seller can write to a buyer who made an offer | "Écrire à l’acheteur" in Offres reçues; the create rule accepts buyer **or** seller | ✅ |
| **Deploy the rules** | `firebase deploy --only firestore:nineeach26:rules` (dry run compiled OK) | 🔜 **needed** |
| Images in messages | Needs Firebase Storage | ⛔ |
| Push notifications | Needs Cloud Functions + FCM | ⛔ |

---

## 2. Other missing functionality

| Area | What was done | Status |
|---|---|---|
| Notifications screen | Built live from real data: new offers received, answers to my offers, unread messages. Tap opens the right screen. "Tout lire" clears the bell badge (time saved on the phone) | ✅ |
| Settings | Dead "Notifications" switch removed. "Supprimer mon compte": password dialog (`showDialog` returns it with `Navigator.pop`) → re-login → deletes my listings + profiles + login. Blocked for the demo account | ✅ |
| Saved settings | Dark mode, campus, recent/saved searches, onboarding seen, notifications read time – `shared_preferences` | ✅ |
| Logout | Stops the live streams so the next user does not see the old data | ✅ |
| Profile when logged out | "Connecte-toi pour voir ton profil" instead of the fake Yassine profile | ✅ |
| Listing photos | Needs Firebase Storage | ⛔ |

---

## 3. Simplification done

| Where | Before | After |
|---|---|---|
| Chat | 2 chat systems (fake + Firebase) | 1 (see 1.2) |
| Offers | `ActivityScreen` and `IncomingOffersScreen` each opened their own Firestore queries; 2 models (`ActivityOffer`, `IncomingOffer`) | `watchSentOffers()` / `watchReceivedOffers()` in `lib/data/offers.dart`, kept in `AppController`; 1 model |
| `ActivityScreen` | 2 nested `StreamBuilder`s + `_ActivityPage` with loading/error flags | one `build()` reading `AppController` |
| `AppController` | 2 separate stream starters + a "load once" method + fake chat state | one `startFirestoreStreams()` / `stopFirestoreStreams()` |
| Profile | `ProfileScreen` streamed the public profile and `ProfilePage` streamed it again; skeleton screen; pull-to-refresh with a `Completer` (useless with live streams); 2 fake "change photo" buttons; stats counted from the wrong list (always 0 transactions) | one profile stream; no skeleton/refresh/fake buttons; stats computed from the seller's own listings |
| Composer | attachment + camera buttons that did nothing | one "Faire une offre" button |

Totals (both passes): 40 files, +1,427 / −2,532 lines; `lib/` went from 14,197 to 13,182 lines.
`flutter analyze`: no issues · `flutter test`: 61 pass · `flutter build apk --debug`: OK.

### Not done on purpose

| Item | Why |
|---|---|
| Rewrite the whole profile UI (~2,900 lines) | It is a finished design covered by layout tests at several screen sizes; rewriting it is high risk for little gain. The logic around it was simplified instead. |
| Replace the custom bottom bar with `NavigationBar` | Changes the agreed look (emerald brief). Needs a team decision. |
| Start with an empty catalogue instead of `MockData` | The widget tests use the mock listings; would need a test rewrite. |
| Split `create_listing_screen.dart` / `search_screen.dart` | Pure code moves, no behaviour change; can be done later. |

---

## 4. Manual test (after deploying the rules)

1. A opens B’s listing → "Écrire au vendeur" → sends "Bonjour" → message at the bottom, single ✓.
2. B: Messages tab shows a badge and a green dot → opens the chat → A now sees ✓✓.
3. A closes and reopens the chat from the listing → old messages are there.
4. A makes an offer → B’s bell shows a notification → B taps it → Offres reçues → "Écrire à l’acheteur" opens the same chat.
5. B accepts → A gets "Offre acceptée"; the chat header shows "Réservé".
6. Settings → dark mode → restart the app → still dark.
7. With a test account (not the demo one): Settings → Supprimer mon compte → wrong password = red message; right password = back to login.

---

## 5. Fake data removed (third pass)

| Before | After |
|---|---|
| `lib/data/local/mock_data.dart` (fake users Yassine/Hana/Adem + 7 fake listings) loaded into the app at start | moved to `test/support/test_data.dart` – used **only by the tests**; the app starts empty and fills from Firestore |
| `favorites = {'calc'}` (a fake liked listing) | empty until Firestore answers |
| Logged-out user id = `'me'` (the fake Yassine) | `''` |
| Every seller shown as "Université de Tunis" | school left empty unless the real public profile has one; the seller card now reads `publicProfiles/{uid}` |
| Invented "Étudiant·e en … Remise en main propre…" text | shown only if the member wrote a bio |
| Green "online" dot on every seller | removed (presence is not tracked) |
| New listings saved with `sellerField: 'Membre 9ach'`, `location: 'Campus'` | taken from the seller's public profile |
| Rating "0.0 ★ · 0 avis" | "Pas encore d’avis" |

Still not real (needs a decision):
- **Listing photos**: the sell form lets you pick one of 4 bundled pictures, because Firebase Storage is off.
- **Registration** saves `location: 'Campus'`, because the form does not ask for it.
