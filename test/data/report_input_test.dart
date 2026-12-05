import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/data/report_input.dart';

void main() {
  test('accepts a bounded French report reason and optional details', () {
    const input = ReportInput(
      targetType: ReportTargetType.listing,
      targetId: 'listing-1',
      targetOwnerId: 'seller-1',
      reason: 'Prix trompeur',
      details: 'Le prix indiqué ne correspond pas à la description.',
    );

    expect(input.validationError, isNull);
    expect(input.toFirestore()['reason'], 'Prix trompeur');
  });

  test('rejects missing reason and overlong details', () {
    const missingReason = ReportInput(
      targetType: ReportTargetType.profile,
      targetId: 'profile-1',
      targetOwnerId: 'profile-1',
      reason: ' ',
    );
    final longDetails = ReportInput(
      targetType: ReportTargetType.listing,
      targetId: 'listing-1',
      targetOwnerId: 'seller-1',
      reason: 'Arnaque présumée',
      details: 'x' * 501,
    );

    expect(missingReason.validationError, isNotNull);
    expect(longDetails.validationError, isNotNull);
  });
}
