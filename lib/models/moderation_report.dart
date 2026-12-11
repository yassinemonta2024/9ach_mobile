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
    this.status = 'open',
    this.resolution = '',
    this.reviewedAt,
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

  /// 'open', 'resolved' or 'dismissed'.
  final String status;

  /// What the moderator wrote when closing the report.
  final String resolution;
  final DateTime? reviewedAt;

  bool get isOpen => status == 'open';

  /// "Ouvert", "Résolu" or "Classé".
  String get statusLabel => switch (status) {
    'resolved' => 'Résolu',
    'dismissed' => 'Classé',
    _ => 'Ouvert',
  };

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
      status: data['status'] as String? ?? 'open',
      resolution: data['resolution'] as String? ?? '',
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// One account as the admin space sees it (`users/{uid}`, moderators only).
class AdminUser {
  const AdminUser({
    required this.id,
    required this.displayName,
    required this.school,
    required this.field,
    this.role = 'member',
    this.accountStatus = 'active',
    this.createdAt,
    this.moderatedAt,
  });

  final String id;
  final String displayName;
  final String school;
  final String field;
  final String role;
  final String accountStatus;
  final DateTime? createdAt;
  final DateTime? moderatedAt;

  bool get isSuspended => accountStatus == 'suspended';
  bool get isModerator => role == 'moderator';

  factory AdminUser.fromJson(String id, Map<String, dynamic> data) {
    String text(String key) => (data[key] as String? ?? '').trim();
    return AdminUser(
      id: id,
      displayName: text('displayName').isEmpty
          ? 'Membre 9ach'
          : text('displayName'),
      school: text('school'),
      field: text('field'),
      role: text('role').isEmpty ? 'member' : text('role'),
      accountStatus: text('accountStatus').isEmpty
          ? 'active'
          : text('accountStatus'),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      moderatedAt: (data['moderatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
