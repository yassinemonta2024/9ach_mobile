import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/core/utils/validators.dart';

void main() {
  test('title must be present and not too long', () {
    expect(validateTitle(''), isNotNull);
    expect(validateTitle('ab'), isNotNull);
    expect(validateTitle('a' * 121), isNotNull);
    expect(validateTitle('Calculatrice Casio'), isNull);
  });

  test('price accepts comma or dot and must be in range', () {
    expect(validatePrice(''), isNotNull);
    expect(validatePrice('abc'), isNotNull);
    expect(validatePrice('0'), isNotNull);
    expect(validatePrice('100001'), isNotNull);
    expect(validatePrice('12,5'), isNull);
    expect(parsePrice('12,5'), 12.5);
  });

  test('offer, review and report limits', () {
    expect(validateOfferAmount('-3'), isNotNull);
    expect(validateOfferAmount('40'), isNull);
    expect(validateReviewComment('  '), isNotNull);
    expect(validateReviewComment('Très bon échange'), isNull);
    expect(validateReportDetails('a' * 501), isNotNull);
    expect(validateReportDetails(''), isNull);
    expect(validateRequiredDescription(''), isNotNull);
    expect(validateOptionalDescription(''), isNull);
  });
}
