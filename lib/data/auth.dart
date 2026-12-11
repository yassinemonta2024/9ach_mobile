// Authentication functions (sign in, register, sign out).
//
// Same style as the course (Chapter 5): simple async functions that the
// screens call directly, with try / catch to turn errors into a message.
// Here the "server" is Firebase instead of a REST API.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firestore_database.dart';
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

/// My public profile (`publicProfiles/{uid}`), to fill the edit form.
Future<Map<String, dynamic>> fetchMyProfile() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) throw const AuthException('Connecte-toi d’abord.');
  final doc = await nineachFirestore
      .collection('publicProfiles')
      .doc(user.uid)
      .get();
  return doc.data() ?? {};
}

/// Saves my profile everywhere it is shown, in one batch:
/// - `users/{uid}` (private) and `publicProfiles/{uid}` (public, which also
///   holds the optional study level and bio);
/// - my listings, which keep a copy of my name, field, institution and
///   location (the institution feeds the home filter).
Future<void> updateMyProfile(PublicProfileInput profile) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) throw const AuthException('Connecte-toi d’abord.');
  final error = profile.validationError;
  if (error != null) throw AuthException(error);
  final values = profile.toFirestore();
  final name = values['displayName']!;
  final now = FieldValue.serverTimestamp();
  final db = nineachFirestore;
  try {
    final myListings = await db
        .collection('listings')
        .where('sellerId', isEqualTo: user.uid)
        .get();
    final batch = db.batch()
      ..update(db.collection('users').doc(user.uid), {
        'displayName': name,
        'school': values['school'],
        'field': values['field'],
        'updatedAt': now,
      })
      ..update(db.collection('publicProfiles').doc(user.uid), {
        ...values,
        'updatedAt': now,
      });
    for (final listing in myListings.docs) {
      batch.update(listing.reference, {
        'sellerName': name,
        'sellerField': values['field'],
        'sellerSchool': values['school'],
        'location': values['location'],
        'updatedAt': now,
      });
    }
    await batch.commit();
    await user.updateDisplayName(name);
  } on FirebaseException catch (error) {
    throw AuthException('Profil non enregistré (${error.code}). Réessaie.');
  }
}

/// The user's name, or "Membre 9ach" when they have none.
String displayNameOf(User user) {
  final name = user.displayName?.trim() ?? '';
  return name.isEmpty ? 'Membre 9ach' : name;
}

/// Logs the user out.
Future<void> signOut() => FirebaseAuth.instance.signOut();

/// Deletes the account: my listings, my profiles, then the login itself.
/// Firebase asks for the password again before such a sensitive action.
Future<void> deleteAccount(String password) async {
  final user = FirebaseAuth.instance.currentUser;
  final email = user?.email;
  if (user == null || email == null) {
    throw const AuthException('Connecte-toi pour supprimer ton compte.');
  }
  if (isSeedDemoEmail(email)) {
    throw const AuthException(
      'Le compte de démonstration ne peut pas être supprimé.',
    );
  }
  try {
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: password),
    );
    final db = nineachFirestore;
    final myListings = await db
        .collection('listings')
        .where('sellerId', isEqualTo: user.uid)
        .get();
    final batch = db.batch();
    for (final listing in myListings.docs) {
      batch.delete(listing.reference);
    }
    batch.delete(db.collection('publicProfiles').doc(user.uid));
    batch.delete(db.collection('users').doc(user.uid));
    await batch.commit();
    await user.delete();
  } on FirebaseAuthException catch (error) {
    throw AuthException(authErrorMessageForCode(error.code));
  } on FirebaseException {
    throw const AuthException(
      'Suppression impossible. Vérifie ta connexion puis réessaie.',
    );
  }
}

/// Changes my password. Firebase asks for the current one first.
Future<void> changePassword({
  required String currentPassword,
  required String newPassword,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  final email = user?.email;
  if (user == null || email == null) {
    throw const AuthException('Connecte-toi pour changer ton mot de passe.');
  }
  try {
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: currentPassword),
    );
    await user.updatePassword(newPassword);
  } on FirebaseAuthException catch (error) {
    throw AuthException(authErrorMessageForCode(error.code));
  }
}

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
