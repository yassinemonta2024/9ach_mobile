import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/core/firebase/firebase_services.dart';

void main() {
  test('uses the approved named Firestore database', () {
    expect(firebaseFirestoreDatabaseId, 'nineeach26');
  });
}
