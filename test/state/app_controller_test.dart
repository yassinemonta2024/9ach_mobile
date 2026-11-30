import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/state/app_controller.dart';

void main() {
  group('AppController offers', () {
    test('rejects offers on an unavailable or self-owned listing', () {
      final controller = AppController();

      expect(controller.submitOffer(listingId: 'notes', amount: 10), isFalse);
      controller.markSold('calc');
      expect(controller.submitOffer(listingId: 'calc', amount: 30), isFalse);
      expect(controller.offers, isEmpty);
    });

    test(
      'accepting an offer reserves the listing and exposes transaction state',
      () {
        final controller = AppController();

        expect(controller.submitOffer(listingId: 'calc', amount: 32), isTrue);
        final offer = controller.offers.single;
        expect(controller.acceptOffer(offer.id), isTrue);
        expect(controller.listingById('calc')!.isAvailable, isFalse);
        expect(controller.listingById('calc')!.status.name, 'reserved');
        expect(controller.offers.single.status.name, 'accepted');
      },
    );
  });

  test('publishing a local listing adds it to shared marketplace state', () {
    final controller = AppController();

    controller.publishListing(
      title: 'Chaise de bureau',
      price: 55,
      category: 'Logement',
      condition: ListingCondition.good,
      description: 'Réglable et disponible à El Manar.',
    );

    expect(controller.listings.first.title, 'Chaise de bureau');
    expect(controller.listings.first.seller.id, 'me');
    expect(controller.listings.first.isAvailable, isTrue);
  });

  test('counteroffer lifecycle reserves, completes, then unlocks a review', () {
    final controller = AppController();
    controller.submitOffer(listingId: 'calc', amount: 30);
    final offerId = controller.offers.single.id;

    expect(controller.counterOffer(offerId, 34), isTrue);
    expect(controller.acceptCounterOffer(offerId), isTrue);
    expect(controller.confirmPickup('calc'), isTrue);
    expect(
      controller.leaveReview(
        listingId: 'calc',
        rating: 5,
        comment: 'Très bien.',
      ),
      isTrue,
    );
    expect(controller.listingById('calc')!.status, ListingStatus.sold);
    expect(controller.reviews.single.rating, 5);
  });

  test('comparison accepts up to three listings from the same category', () {
    final controller = AppController();

    expect(controller.toggleComparison('calc'), isTrue);
    expect(controller.toggleComparison('laptop'), isFalse);
    expect(controller.comparisonIds, contains('calc'));
  });

  group('AppController messaging', () {
    test('threads are separate per conversation', () {
      final controller = AppController();
      final calc = controller.messagesIn('calc');
      final laptop = controller.messagesIn('laptop');

      expect(calc, isNotEmpty);
      expect(laptop, isNotEmpty);
      expect(calc.every((m) => m.conversationId == 'calc'), isTrue);
      expect(
        calc.map((m) => m.sentAt).toList(),
        orderedEquals([...calc.map((m) => m.sentAt)]..sort()),
      );
    });

    test('sending adds a message from the current user', () {
      final controller = AppController();

      expect(controller.sendMessage('calc', '   '), isFalse);
      expect(controller.sendMessage('calc', '  Salut  '), isTrue);
      final last = controller.lastMessageIn('calc')!;
      expect(last.text, 'Salut');
      expect(last.senderId, controller.currentUserId);
      expect(controller.sortedConversations.first.id, 'calc');
    });

    test('unread counts only the other person and clear on read', () {
      final controller = AppController();

      expect(controller.unreadIn('calc'), 2);
      controller.markConversationRead('calc');
      expect(controller.unreadIn('calc'), 0);
    });

    test('conversationFor creates one thread per listing', () {
      final controller = AppController();
      final lamp = controller.listingById('lamp')!;

      final first = controller.conversationFor(lamp);
      final again = controller.conversationFor(lamp);
      expect(identical(first, again), isTrue);
      expect(first.person.id, lamp.seller.id);
      expect(controller.messagesIn('lamp'), isEmpty);
    });
  });
}
