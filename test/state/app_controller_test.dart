import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_data.dart';

import 'package:nineach/data/profile.dart' show sellerRatingsFrom;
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

    test('a favourite whose price dropped raises a notification', () {
      final app = AppController()..listings.addAll(TestData.listings);
      expect(app.notifications, isEmpty);

      app.favorites.add('calc'); // 45 -> 38 DT
      app.favorites.add('laptop'); // no price drop
      final drops = app.notifications;
      expect(drops.map((n) => n.kind), [NotificationKind.priceDrop]);
      expect(drops.single.listingId, 'calc');
      expect(drops.single.body, contains('45 à 38 DT'));
    });

    test('"Tout lire" clears the badge', () {
      final app = AppController()
        ..receivedOffers = [offer(status: 'pending', received: true)];

      expect(app.unreadNotifications, 1);
      app.markNotificationsRead();
      expect(app.unreadNotifications, 0);
    });
  });

  group('Seller ratings from reviews', () {
    ProfileReview review(String seller, int rating) => ProfileReview(
      id: '$seller-$rating-${DateTime.now().microsecondsSinceEpoch}',
      authorName: 'Lina',
      rating: rating,
      comment: 'Top',
      sellerId: seller,
    );

    test('average and count per seller, invalid ratings ignored', () {
      final ratings = sellerRatingsFrom([
        review('hana', 5),
        review('hana', 4),
        review('adem', 3),
        review('adem', 0),
      ]);
      expect(ratings['hana']!.average, 4.5);
      expect(ratings['hana']!.count, 2);
      expect(ratings['adem']!.count, 1);
      expect(ratings['nobody'], isNull);
    });

    test('enrichSeller applies the computed rating, photo and institution', () {
      const seller = UserProfile(
        id: 'x',
        name: 'Sami',
        initials: 'S',
        school: '',
        field: 'Droit',
        location: 'Sfax',
      );
      final app = AppController()
        ..sellerRatings = {'x': const SellerRating(average: 4.2, count: 5)}
        ..publicProfiles = {
          'x': {
            'school': 'Université de Sfax',
            'photoUrl': 'https://res.cloudinary.com/a.jpg',
            'phone': '+216 22 123 456',
          },
        };
      final enriched = app.enrichSeller(seller);
      expect(enriched.rating, 4.2);
      expect(enriched.reviewCount, 5);
      expect(enriched.school, 'Université de Sfax');
      expect(enriched.photoUrl, 'https://res.cloudinary.com/a.jpg');
      expect(enriched.phone, '+216 22 123 456');
    });
  });

  group('Listing gallery and price history', () {
    test('imageUrls and previousPriceTnd survive fromJson / toJson', () {
      final listing = Listing.fromJson({
        'id': 'l1',
        'title': 'Vélo',
        'priceTnd': 120,
        'previousPriceTnd': 150,
        'category': 'Mobilité',
        'condition': 'good',
        'imageUrl': 'https://res.cloudinary.com/1.jpg',
        'imageUrls': [
          'https://res.cloudinary.com/1.jpg',
          'https://res.cloudinary.com/2.jpg',
        ],
        'sellerId': 's',
        'sellerName': 'Sami',
        'status': 'active',
      });
      expect(listing.images, hasLength(2));
      expect(listing.images.first, 'https://res.cloudinary.com/1.jpg');
      expect(listing.previousPrice, 150);
      expect(listing.hasPriceDrop, isTrue);
      expect(listing.toJson()['imageUrls'], listing.images);
    });

    test('a higher previous price is the only one that counts as a drop', () {
      final listing = Listing.fromJson({
        'id': 'l2',
        'title': 'Livre',
        'priceTnd': 30,
        'previousPriceTnd': 20,
        'imageUrl': 'https://res.cloudinary.com/1.jpg',
        'sellerId': 's',
      });
      expect(listing.previousPrice, isNull);
      expect(listing.images, ['https://res.cloudinary.com/1.jpg']);
    });
  });

  group('AppController settings', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('institution filter and searches survive a restart', () async {
      final first = AppController();
      await first.loadSettings();
      first
        ..setInstitutionFilter('Université de Sousse')
        ..saveSearch('livre')
        ..toggleSavedSearch('vélo');
      await Future<void>.delayed(Duration.zero);

      final restarted = AppController();
      await restarted.loadSettings();
      expect(restarted.institutionFilter, 'Université de Sousse');
      expect(restarted.recentSearches, ['livre']);
      expect(restarted.savedSearches, {'vélo'});
    });
  });
}
