import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// The Firestore database selected for the 9ach Firebase project.
///
/// Firebase defaults to `(default)`, but this project intentionally uses the
/// named `nineeach26` database created in the Firebase console.
const firebaseFirestoreDatabaseId = 'nineeach26';

FirebaseFirestore get nineachFirestore => FirebaseFirestore.instanceFor(
  app: Firebase.app(),
  databaseId: firebaseFirestoreDatabaseId,
);
