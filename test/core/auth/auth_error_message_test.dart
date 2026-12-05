import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/core/auth/auth_repository.dart';

void main() {
  test('identifies only the dedicated Gmail-formatted seed identities', () {
    expect(isSeedDemoEmail('yasmine.bensalem.9ach@gmail.com'), isTrue);
    expect(isSeedDemoEmail('student@gmail.com'), isFalse);
    expect(isSeedDemoEmail('demo@nineach.test'), isFalse);
  });

  test('maps Firebase credential errors to safe French messages', () {
    expect(
      authErrorMessageForCode('invalid-credential'),
      'E-mail ou mot de passe incorrect.',
    );
    expect(
      authErrorMessageForCode('email-already-in-use'),
      'Un compte existe déjà avec cet e-mail.',
    );
  });

  test('does not expose unknown Firebase errors to users', () {
    expect(
      authErrorMessageForCode('internal-error'),
      'Une erreur est survenue. Réessaie dans un instant.',
    );
  });
}
