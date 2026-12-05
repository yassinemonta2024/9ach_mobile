enum ReportTargetType { listing, profile }

class ReportInput {
  const ReportInput({
    required this.targetType,
    required this.targetId,
    required this.targetOwnerId,
    required this.reason,
    this.details = '',
  });

  final ReportTargetType targetType;
  final String targetId;
  final String targetOwnerId;
  final String reason;
  final String details;

  String? get validationError {
    if (targetId.trim().isEmpty || targetOwnerId.trim().isEmpty) {
      return 'Le contenu à signaler est introuvable.';
    }
    if (reason.trim().isEmpty || reason.trim().length > 120) {
      return 'Choisis un motif de signalement valide.';
    }
    if (details.trim().length > 500) {
      return 'Les détails ne doivent pas dépasser 500 caractères.';
    }
    return null;
  }

  Map<String, String> toFirestore() {
    final error = validationError;
    if (error != null) throw ArgumentError.value(this, 'report', error);
    return {
      'targetType': targetType.name,
      'targetId': targetId.trim(),
      'targetOwnerId': targetOwnerId.trim(),
      'reason': reason.trim(),
      'details': details.trim(),
    };
  }
}
