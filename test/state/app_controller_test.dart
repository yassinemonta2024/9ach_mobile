import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/state/app_controller.dart';

void main() {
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
