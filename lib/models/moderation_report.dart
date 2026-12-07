import 'package:cloud_firestore/cloud_firestore.dart';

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
