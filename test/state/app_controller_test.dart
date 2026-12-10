import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_data.dart';

import 'package:nineach/models/models.dart';
import 'package:nineach/state/app_controller.dart';

// Without Firebase, nobody is logged in: AppController.currentUserId is ''.
const me = '';
const other = 'other-user';

ChatThread thread({
  required String lastSender,
  required DateTime lastAt,
  Map<String, DateTime> readAt = const {},
}) => ChatThread(
  id: 't1',
  listing: TestData.listings.first,
  otherUser: TestData.listings.first.seller,
  lastMessage: 'Salut',
  lastMessageAt: lastAt,
  lastMessageSenderId: lastSender,
  lastReadAt: readAt,
);

Offer offer({required String status, required bool received}) => Offer(
  id: 'o1',
  listingId: 'calc',
  listingTitle: 'Calculatrice',
  sellerId: received ? me : other,
  sellerName: 'Vendeur',
  buyerId: received ? other : me,
  buyerName: 'Sami',
  amount: 40,
  message: '',
  status: status,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 2),
  received: received,
);

void main() {
  final noon = DateTime(2026, 1, 1, 12);

  group('ChatThread.isUnreadFor', () {
    test('a message from the other person after my last visit is unread', () {
      expect(thread(lastSender: other, lastAt: noon).isUnreadFor(me), isTrue);
    });

    test('my own last message is never unread for me', () {
      expect(thread(lastSender: me, lastAt: noon).isUnreadFor(me), isFalse);
    });

    test('opening the chat after the message makes it read', () {
      final t = thread(
        lastSender: other,
        lastAt: noon,
        readAt: {me: noon.add(const Duration(minutes: 1))},
      );
      expect(t.isUnreadFor(me), isFalse);
    });
  });

  group('AppController notifications', () {
    test('lists new offers, answers and unread messages, newest first', () {
      final app = AppController()
        ..receivedOffers = [offer(status: 'pending', received: true)]
        ..sentOffers = [offer(status: 'accepted', received: false)]
        ..threads = [thread(lastSender: other, lastAt: noon)];

      expect(app.unreadMessages, 1);
      expect(app.notifications.map((n) => n.kind), [
        NotificationKind.offerAnswered, // 2 Jan (answer time)
        NotificationKind.message, // 1 Jan, 12:00
        NotificationKind.offerReceived, // 1 Jan, 00:00
      ]);
    });

    test('a pending offer I sent and a refused one I received are ignored', () {
      final app = AppController()
        ..sentOffers = [offer(status: 'pending', received: false)]
        ..receivedOffers = [offer(status: 'refused', received: true)];

      expect(app.notifications, isEmpty);
    });

    test('"Tout lire" clears the badge', () {
      final app = AppController()
        ..receivedOffers = [offer(status: 'pending', received: true)];

      expect(app.unreadNotifications, 1);
      app.markNotificationsRead();
      expect(app.unreadNotifications, 0);
    });
  });

  group('AppController settings', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('campus and searches survive a restart', () async {
      final first = AppController();
      await first.loadSettings();
      first
        ..setCampus('Sousse')
        ..saveSearch('livre')
        ..toggleSavedSearch('vélo');
      await Future<void>.delayed(Duration.zero);

      final restarted = AppController();
      await restarted.loadSettings();
      expect(restarted.campus, 'Sousse');
      expect(restarted.recentSearches, ['livre']);
      expect(restarted.savedSearches, {'vélo'});
    });
  });
}
