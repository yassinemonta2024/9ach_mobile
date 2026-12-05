import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/core/firebase/user_profile_input.dart';

bool isSeedDemoEmail(String email) {
  return RegExp(r'^[a-z0-9.]+\.9ach@gmail\.com$', caseSensitive: false)
      .hasMatch(email.trim());
}

abstract interface class AuthRepository {
  Stream<bool> signedInChanges();

  Future<void> signIn({required String email, required String password});

  Future<void> register({
    required String email,
    required String password,
    required UserProfileInput profile,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? nineachFirestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Stream<bool> signedInChanges() =>
      _auth.authStateChanges().map((user) => user != null);

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(authErrorMessageForCode(error.code));
    }
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    required UserProfileInput profile,
  }) async {
    final profileError = profile.validationError;
    if (profileError != null) throw AuthException(profileError);

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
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
      final batch = _firestore.batch()
        ..set(_firestore.collection('users').doc(user.uid), profileData)
        ..set(
          _firestore.collection('publicProfiles').doc(user.uid),
          publicProfileData,
        );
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

  @override
  Future<void> sendPasswordReset(String email) async {
    if (isSeedDemoEmail(email)) {
      throw const AuthException(
        'Ce compte de démonstration utilise le mot de passe fourni par l’administrateur.',
      );
    }
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthException(authErrorMessageForCode(error.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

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
