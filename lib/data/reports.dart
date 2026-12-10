// Report function: send a report (signalement) about a listing or a user.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firestore_database.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/models/models.dart';

/// Saves a new report in `reports/` with the status "open".
Future<void> submitReport({
  required ReportInput input,
  required String targetLabel,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour envoyer un signalement.');
  }
  if (input.targetOwnerId == user.uid) {
    throw const AuthException('Tu ne peux pas signaler ton propre contenu.');
  }
  final label = targetLabel.trim();
  if (label.isEmpty || label.length > 160) {
    throw const AuthException('Le contenu à signaler est invalide.');
  }

  // .add() creates a new document with an automatic id.
  await nineachFirestore.collection('reports').add({
    ...input.toFirestore(),
    'targetLabel': label,
    'reporterId': user.uid,
    'reporterName': displayNameOf(user),
    'status': 'open',
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
}
