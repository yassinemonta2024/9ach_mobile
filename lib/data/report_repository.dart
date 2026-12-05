import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/data/report_input.dart';

class ReportRepository {
  ReportRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? nineachFirestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<void> submit({
    required ReportInput input,
    required String targetLabel,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Connecte-toi pour envoyer un signalement.');
    }
    if (input.targetOwnerId == user.uid) {
      throw const AuthException('Tu ne peux pas signaler ton propre contenu.');
    }
    final data = input.toFirestore();
    final label = targetLabel.trim();
    if (label.isEmpty || label.length > 160) {
      throw const AuthException('Le contenu à signaler est invalide.');
    }
    await _firestore.collection('reports').add({
      ...data,
      'targetLabel': label,
      'reporterId': user.uid,
      'reporterName': user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Membre 9ach',
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
