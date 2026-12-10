// Moderation functions (for moderators): read the open reports, close them,
// remove a listing, suspend or reactivate an account.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firestore_database.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/models/models.dart';

/// Listens to my role and account status (`users/{uid}`): moderator?
/// suspended?
Stream<AccountAccess> watchMyAccess(String uid) {
  return nineachFirestore
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => AccountAccess.fromJson(doc.data()));
}

/// Listens to the reports that are still open, newest first.
Stream<List<ModerationReport>> watchOpenReports() {
  return nineachFirestore
      .collection('reports')
      .where('status', isEqualTo: 'open')
      .snapshots()
      .map((snapshot) {
        final reports = snapshot.docs
            .map(
              (doc) => ModerationReport.fromJson({...doc.data(), 'id': doc.id}),
            )
            .toList();
        reports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return reports;
      });
}

/// Closes a report: "dismissed" (rejected) or "resolved".
Future<void> resolveReport({
  required String reportId,
  required bool dismissed,
  String resolution = '',
}) async {
  final moderator = _requireModerator();
  await nineachFirestore.collection('reports').doc(reportId).update({
    'status': dismissed ? 'dismissed' : 'resolved',
    'resolution': resolution.trim(),
    'reviewedAt': FieldValue.serverTimestamp(),
    'reviewedBy': moderator.uid,
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

/// Deletes the reported listing and closes the report, together.
Future<void> removeListing({
  required String listingId,
  required String reportId,
}) async {
  final moderator = _requireModerator();
  final db = nineachFirestore;
  // A transaction reads then writes: both changes happen, or none.
  await db.runTransaction((transaction) async {
    final listing = db.collection('listings').doc(listingId);
    final report = db.collection('reports').doc(reportId);
    if (!(await transaction.get(listing)).exists) {
      throw const AuthException('Cette annonce n’existe plus.');
    }
    if (!(await transaction.get(report)).exists) {
      throw const AuthException('Ce signalement n’existe plus.');
    }
    transaction.delete(listing);
    transaction.update(report, {
      'status': 'resolved',
      'resolution': 'Annonce retirée par la modération.',
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': moderator.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });
}

/// Suspends ([suspended] = true) or reactivates a user account.
Future<void> changeAccountStatus({
  required String userId,
  required bool suspended,
}) async {
  final moderator = _requireModerator();
  await nineachFirestore.collection('users').doc(userId).update({
    'accountStatus': suspended ? 'suspended' : 'active',
    'moderatedAt': FieldValue.serverTimestamp(),
    'moderatedBy': moderator.uid,
  });
}

User _requireModerator() {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour accéder à la modération.');
  }
  return user;
}
