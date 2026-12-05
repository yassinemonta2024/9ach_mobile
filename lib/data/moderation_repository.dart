import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';

class ModerationReport {
  const ModerationReport({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.targetOwnerId,
    required this.targetLabel,
    required this.reason,
    required this.details,
    required this.reporterName,
    required this.createdAt,
  });

  final String id;
  final String targetType;
  final String targetId;
  final String targetOwnerId;
  final String targetLabel;
  final String reason;
  final String details;
  final String reporterName;
  final DateTime createdAt;

  factory ModerationReport.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    return ModerationReport(
      id: document.id,
      targetType: data['targetType'] as String? ?? 'listing',
      targetId: data['targetId'] as String? ?? '',
      targetOwnerId: data['targetOwnerId'] as String? ?? '',
      targetLabel: data['targetLabel'] as String? ?? 'Contenu signalé',
      reason: data['reason'] as String? ?? 'Motif non précisé',
      details: data['details'] as String? ?? '',
      reporterName: data['reporterName'] as String? ?? 'Membre 9ach',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0),
    );
  }
}

class ModerationRepository {
  ModerationRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? nineachFirestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<List<ModerationReport>> watchOpenReports() => _firestore
      .collection('reports')
      .where('status', isEqualTo: 'open')
      .snapshots()
      .map((snapshot) {
        final reports = snapshot.docs.map(ModerationReport.fromFirestore).toList();
        reports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return reports;
      });

  Future<void> resolveReport({
    required String reportId,
    required bool dismissed,
    String resolution = '',
  }) async {
    final moderator = _requireModerator();
    await _firestore.collection('reports').doc(reportId).update({
      'status': dismissed ? 'dismissed' : 'resolved',
      'resolution': resolution.trim(),
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': moderator.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeListing({
    required String listingId,
    required String reportId,
  }) async {
    final moderator = _requireModerator();
    await _firestore.runTransaction((transaction) async {
      final listing = _firestore.collection('listings').doc(listingId);
      final report = _firestore.collection('reports').doc(reportId);
      final listingSnapshot = await transaction.get(listing);
      final reportSnapshot = await transaction.get(report);
      if (!listingSnapshot.exists) {
        throw const AuthException('Cette annonce n’existe plus.');
      }
      if (!reportSnapshot.exists) {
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

  Future<void> changeAccountStatus({
    required String userId,
    required bool suspended,
  }) async {
    final moderator = _requireModerator();
    await _firestore.collection('users').doc(userId).update({
      'accountStatus': suspended ? 'suspended' : 'active',
      'moderatedAt': FieldValue.serverTimestamp(),
      'moderatedBy': moderator.uid,
    });
  }

  User _requireModerator() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Connecte-toi pour accéder à la modération.');
    }
    return user;
  }
}
