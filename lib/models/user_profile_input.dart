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

/// Study levels offered in the profile form, in the order they are shown.
const studyLevels = <String>[
  'Cycle préparatoire',
  'Licence 1',
  'Licence 2',
  'Licence 3',
  'Master 1',
  'Master 2',
  'Cycle ingénieur',
  'Doctorat',
  'Autre',
];

/// Maximum length of the optional public bio.
const profileBioMaxLength = 80;

/// A Tunisian mobile or landline number in the "+216 22 123 456" form, or
/// null when [input] is not one. Accepts spaces, dots, dashes and an optional
/// +216 / 00216 prefix.
String? normalizeTunisianPhone(String input) {
  var digits = input.replaceAll(RegExp(r'[\s.\-()]'), '');
  if (digits.startsWith('+216')) {
    digits = digits.substring(4);
  } else if (digits.startsWith('00216')) {
    digits = digits.substring(5);
  }
  if (!RegExp(r'^[2-9]\d{7}$').hasMatch(digits)) return null;
  return '+216 ${digits.substring(0, 2)} ${digits.substring(2, 5)} '
      '${digits.substring(5)}';
}

/// What the "Modifier mon profil" form saves in `publicProfiles/{uid}`.
///
/// [studyLevel], [bio], [photoUrl] and [phone] are optional: '' means
/// "not given".
class PublicProfileInput {
  const PublicProfileInput({
    required this.displayName,
    required this.school,
    required this.field,
    required this.location,
    this.studyLevel = '',
    this.bio = '',
    this.photoUrl = '',
    this.phone = '',
  });

  final String displayName;
  final String school;
  final String field;
  final String location;
  final String studyLevel;
  final String bio;

  /// Cloudinary HTTPS URL of the profile photo.
  final String photoUrl;

  /// Tunisian number, shown on the public profile.
  final String phone;

  /// A French message for the first invalid value, or null.
  String? get validationError {
    final required = <String, (String, int)>{
      'Le nom': (displayName.trim(), 80),
      'L’établissement': (school.trim(), 120),
      'La filière': (field.trim(), 120),
      'La localisation': (location.trim(), 120),
    };
    for (final MapEntry(key: label, value: (text, max)) in required.entries) {
      if (text.isEmpty) return '$label est obligatoire.';
      if (text.length > max) return '$label dépasse $max caractères.';
    }
    final level = studyLevel.trim();
    if (level.isNotEmpty && !studyLevels.contains(level)) {
      return 'Choisis un niveau d’études dans la liste.';
    }
    if (bio.trim().length > profileBioMaxLength) {
      return 'La présentation dépasse $profileBioMaxLength caractères.';
    }
    final photo = photoUrl.trim();
    if (photo.isNotEmpty &&
        (!photo.startsWith('https://res.cloudinary.com/') ||
            photo.length > 2000)) {
      return 'La photo de profil est invalide.';
    }
    if (phone.trim().isNotEmpty && normalizeTunisianPhone(phone) == null) {
      return 'Numéro invalide : 8 chiffres, ex. 22 123 456.';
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
      'location': location.trim(),
      'studyLevel': studyLevel.trim(),
      'bio': bio.trim(),
      'photoUrl': photoUrl.trim(),
      'phone': phone.trim().isEmpty ? '' : normalizeTunisianPhone(phone)!,
    };
  }
}
