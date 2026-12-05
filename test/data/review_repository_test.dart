import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/data/review_repository.dart';

void main() {
  test('review ID allows exactly one review per buyer and listing', () {
    expect(
      ReviewRepository.idFor('listing-42', 'buyer-9'),
      'listing-42--buyer-9',
    );
  });
}
