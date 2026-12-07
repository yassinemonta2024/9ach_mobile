// Authentication functions (sign in, register, sign out).
//
// Same style as the course (Chapter 5): simple async functions that the
// screens call directly, with try / catch to turn errors into a message.
// Here the "server" is Firebase instead of a REST API.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/models/models.dart';

/// Logs the user in with an e-mail and a password.
Future<void> signIn({required String email, required String password}) async {
  try {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  } on FirebaseAuthException catch (error) {
    throw AuthException(authErrorMessageForCode(error.code));
  }
}

/// Creates the account, then saves the profile in Firestore:
/// - `users/{uid}`: the full (private) profile
/// - `publicProfiles/{uid}`: what other students can see
Future<void> register({
  required String email,
  required String password,
  required UserProfileInput profile,
}) async {
  final profileError = profile.validationError;
  if (profileError != null) throw AuthException(profileError);

  try {
    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
    final user = credential.user;
    if (user == null) {
      throw const AuthException(
        'Le compte n’a pas pu être créé. Réessaie dans un instant.',
      );
    }

    final profileData = <String, Object?>{
      ...profile.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final publicProfileData = <String, Object?>{
      'displayName': profileData['displayName'],
      'school': profileData['school'],
      'field': profileData['field'],
      'location': 'Campus',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // A batch writes both documents together: both are saved, or none.
    final db = nineachFirestore;
    final batch = db.batch()
      ..set(db.collection('users').doc(user.uid), profileData)
      ..set(db.collection('publicProfiles').doc(user.uid), publicProfileData);
    await batch.commit();
    await user.updateDisplayName(profileData['displayName']! as String);
  } on AuthException {
    rethrow;
  } on FirebaseAuthException catch (error) {
    throw AuthException(authErrorMessageForCode(error.code));
  } on FirebaseException {
    throw const AuthException(
      'Le compte a été créé, mais le profil n’a pas pu être enregistré. '
      'Réessaie dans un instant.',
    );
  }
}

/// True for the demo accounts created by the seed script (xxx.9ach@gmail.com).
bool isSeedDemoEmail(String email) {
  return RegExp(
    r'^[a-z0-9.]+\.9ach@gmail\.com$',
    caseSensitive: false,
  ).hasMatch(email.trim());
}

/// Sends a password reset e-mail.
Future<void> sendPasswordReset(String email) async {
  if (isSeedDemoEmail(email)) {
    throw const AuthException(
      'Ce compte de démonstration utilise le mot de passe fourni par l’administrateur.',
    );
  }
  try {
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
  } on FirebaseAuthException catch (error) {
    throw AuthException(authErrorMessageForCode(error.code));
  }
}

/// The user's name, or "Membre 9ach" when they have none.
String displayNameOf(User user) {
  final name = user.displayName?.trim() ?? '';
  return name.isEmpty ? 'Membre 9ach' : name;
}

/// Logs the user out.
Future<void> signOut() => FirebaseAuth.instance.signOut();

/// Error with a message that can be shown to the user (in a SnackBar).
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Turns a Firebase error code into a French message.
String authErrorMessageForCode(String code) {
  switch (code) {
    case 'invalid-credential':
    case 'user-not-found':
    case 'wrong-password':
      return 'E-mail ou mot de passe incorrect.';
    case 'email-already-in-use':
      return 'Un compte existe déjà avec cet e-mail.';
    case 'invalid-email':
      return 'L’adresse e-mail est invalide.';
    case 'weak-password':
      return 'Le mot de passe doit contenir au moins 6 caractères.';
    case 'user-disabled':
      return 'Ce compte a été désactivé.';
    case 'too-many-requests':
      return 'Trop de tentatives. Réessaie plus tard.';
    case 'network-request-failed':
      return 'Connexion Internet indisponible.';
    default:
      return 'Une erreur est survenue. Réessaie dans un instant.';
  }
}
