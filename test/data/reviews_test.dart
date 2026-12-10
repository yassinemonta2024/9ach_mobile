import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/data/reviews.dart';

void main() {
  test('review ID allows exactly one review per buyer and listing', () {
    expect(reviewIdFor('listing-42', 'buyer-9'), 'listing-42--buyer-9');
  });
}
