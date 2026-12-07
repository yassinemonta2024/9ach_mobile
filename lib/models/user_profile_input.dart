/// The user-controlled fields accepted when creating or updating a profile.
///
/// Privileged fields such as role, account status, and ratings deliberately do
/// not belong to this type, so they cannot be sent from the Flutter client.
class UserProfileInput {
  const UserProfileInput({
    required this.displayName,
    required this.school,
    required this.field,
  });

  final String displayName;
  final String school;
  final String field;

  String? get validationError {
    final values = <String, String>{
      'displayName': displayName.trim(),
      'school': school.trim(),
      'field': field.trim(),
    };

    for (final entry in values.entries) {
      if (entry.value.isEmpty) return '${entry.key} is required.';
    }

    if (values['displayName']!.length > 80) {
      return 'displayName must be at most 80 characters.';
    }
    if (values['school']!.length > 120) {
      return 'school must be at most 120 characters.';
    }
    if (values['field']!.length > 120) {
      return 'field must be at most 120 characters.';
    }

    return null;
  }

  Map<String, String> toFirestore() {
    final error = validationError;
    if (error != null) throw ArgumentError.value(this, 'profile', error);

    return {
      'displayName': displayName.trim(),
      'school': school.trim(),
      'field': field.trim(),
    };
  }
}
