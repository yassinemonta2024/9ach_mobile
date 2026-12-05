import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/core/auth/account_access.dart';

void main() {
  group('AccountAccess', () {
    test('keeps legacy profiles active members', () {
      final access = AccountAccess.fromFirestore(const {});

      expect(access.role, AccountRole.member);
      expect(access.status, AccountStatus.active);
      expect(access.canUseMarketplace, isTrue);
      expect(access.isModerator, isFalse);
    });

    test('recognises a server-managed moderator role', () {
      final access = AccountAccess.fromFirestore(const {
        'role': 'moderator',
        'accountStatus': 'active',
      });

      expect(access.isModerator, isTrue);
      expect(access.canUseMarketplace, isTrue);
    });

    test('suspension wins over any role', () {
      final access = AccountAccess.fromFirestore(const {
        'role': 'moderator',
        'accountStatus': 'suspended',
      });

      expect(access.isModerator, isFalse);
      expect(access.canUseMarketplace, isFalse);
    });
  });
}
