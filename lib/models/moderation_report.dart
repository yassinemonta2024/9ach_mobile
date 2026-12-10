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

  /// Chapitre 5 §4: JSON map -> Dart object. Firestore gives the map
  /// (`doc.data()`); the document id is added under `id`.
  factory ModerationReport.fromJson(Map<String, dynamic> data) {
    return ModerationReport(
      id: data['id'] as String? ?? '',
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
