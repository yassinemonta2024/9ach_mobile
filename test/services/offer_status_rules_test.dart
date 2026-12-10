import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/services/offer_status_rules.dart';

void main() {
  test('only a pending offer on an active listing can be accepted', () {
    expect(
      offerResponseError(
        offerStatus: 'pending',
        listingStatus: 'active',
        accepted: true,
      ),
      isNull,
    );
    expect(
      offerResponseError(
        offerStatus: 'pending',
        listingStatus: 'reserved',
        accepted: true,
      ),
      isNotNull,
    );
  });

  test('a seller can refuse only a pending offer', () {
    expect(
      offerResponseError(
        offerStatus: 'accepted',
        listingStatus: 'reserved',
        accepted: false,
      ),
      isNotNull,
    );
  });
}
