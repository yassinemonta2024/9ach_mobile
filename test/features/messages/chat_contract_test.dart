import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/features/messages/data/firebase_chat_repository.dart';

void main() {
  group('conversationIdFor', () {
    test(
      'is stable regardless of the user that opens the same listing chat',
      () {
        expect(
          conversationIdFor(
            listingId: 'calculator-42',
            firstUserId: 'buyer-uid',
            secondUserId: 'seller-uid',
          ),
          conversationIdFor(
            listingId: 'calculator-42',
            firstUserId: 'seller-uid',
            secondUserId: 'buyer-uid',
          ),
        );
      },
    );

    test('separates conversations about different listings', () {
      expect(
        conversationIdFor(
          listingId: 'calculator-42',
          firstUserId: 'buyer-uid',
          secondUserId: 'seller-uid',
        ),
        isNot(
          conversationIdFor(
            listingId: 'laptop-42',
            firstUserId: 'buyer-uid',
            secondUserId: 'seller-uid',
          ),
        ),
      );
    });
  });

  group('chat input', () {
    test('trims a valid message and rejects blank or oversized text', () {
      expect(normalizeChatText('  Bonjour !  '), 'Bonjour !');
      expect(normalizeChatText('   '), isNull);
      expect(normalizeChatText('a' * 2001), isNull);
    });
  });
}
