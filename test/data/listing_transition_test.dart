import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/data/listing_transition.dart';

void main() {
  test('an active or reserved listing can become sold', () {
    expect(listingStatusChangeError(current: 'active', next: 'sold'), isNull);
    expect(listingStatusChangeError(current: 'reserved', next: 'sold'), isNull);
  });

  test('a sold listing cannot be sold again', () {
    expect(
      listingStatusChangeError(current: 'sold', next: 'sold'),
      isNotNull,
    );
  });
}
