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

/// Every report (open and closed), newest first: the admin history.
Stream<List<ModerationReport>> watchAllReports() {
  return nineachFirestore.collection('reports').limit(500).snapshots().map((
    snapshot,
  ) {
    final reports = snapshot.docs
        .map((doc) => ModerationReport.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
    reports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return reports;
  });
}

/// Every listing, whatever its status (active, reserved, sold, draft),
/// newest first: the admin catalogue.
Stream<List<Listing>> watchAllListingsForModeration() {
  return nineachFirestore.collection('listings').limit(1000).snapshots().map((
    snapshot,
  ) {
    final listings = [
      for (final doc in snapshot.docs)
        Listing.fromJson({...doc.data(), 'id': doc.id}),
    ];
    final epoch = DateTime(0);
    listings.sort(
      (a, b) => (b.publishedAt ?? epoch).compareTo(a.publishedAt ?? epoch),
    );
    return listings;
  });
}

/// Every account (`users`, readable by moderators only), by name.
Stream<List<AdminUser>> watchAllUsers() {
  return nineachFirestore.collection('users').limit(1000).snapshots().map((
    snapshot,
  ) {
    final users = [
      for (final doc in snapshot.docs) AdminUser.fromJson(doc.id, doc.data()),
    ];
    users.sort(
      (a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
    );
    return users;
  });
}

/// Deletes a listing as a moderator, with or without a report, and closes
/// every open report about it in the same batch.
Future<void> removeListingAsModerator(String listingId) async {
  final moderator = _requireModerator();
  final db = nineachFirestore;
  try {
    final reports = await db
        .collection('reports')
        .where('targetId', isEqualTo: listingId)
        .get();
    final batch = db.batch()..delete(db.collection('listings').doc(listingId));
    for (final report in reports.docs) {
      if (report.data()['status'] != 'open') continue;
      batch.update(report.reference, {
        'status': 'resolved',
        'resolution': 'Annonce retirée par l’administration.',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': moderator.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  } on FirebaseException catch (error) {
    throw AuthException('Annonce non retirée (${error.code}).');
  }
}

/// Deletes every listing of [userId] (e.g. after a suspension for spam).
/// Returns how many were removed.
Future<int> removeAllListingsOf(String userId) async {
  _requireModerator();
  final db = nineachFirestore;
  try {
    final listings = await db
        .collection('listings')
        .where('sellerId', isEqualTo: userId)
        .get();
    // A batch holds at most 500 writes.
    for (var i = 0; i < listings.docs.length; i += 400) {
      final batch = db.batch();
      for (final doc in listings.docs.skip(i).take(400)) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    return listings.docs.length;
  } on FirebaseException catch (error) {
    throw AuthException('Annonces non retirées (${error.code}).');
  }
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
      'resolution': 'Annonce retirée par l’administration.',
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
    throw const AuthException(
      'Connecte-toi pour accéder à l’espace administrateur.',
    );
  }
  return user;
}
