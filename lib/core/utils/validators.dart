/// Form validators (Chapitre 3 §3.3 — validator).
///
/// Each function follows the course rule: it returns an error message when the
/// value is invalid, or `null` when it is valid. They are used as
/// `TextFormField(validator: ...)` inside a `Form` with a
/// `GlobalKey<FormState>`, and the limits match `firestore.rules`.
library;

/// Reads a price typed by the user ("12,5" or "12.5"); null if not a number.
double? parsePrice(String? value) =>
    double.tryParse((value ?? '').trim().replaceAll(',', '.'));

String? validateTitle(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Ajoute un titre.';
  if (text.length < 3) return 'Le titre est trop court.';
  if (text.length > 120) return 'Le titre est trop long (120 max).';
  return null;
}

String? validatePrice(String? value) {
  final amount = parsePrice(value);
  if (value == null || value.trim().isEmpty) return 'Indique un prix.';
  if (amount == null) return 'Le prix doit être un nombre.';
  if (amount <= 0) return 'Le prix doit être supérieur à 0.';
  if (amount > 100000) return 'Le prix est trop élevé.';
  return null;
}

/// Description is optional when publishing (a default text is used).
String? validateOptionalDescription(String? value) {
  if ((value?.trim().length ?? 0) > 1000) {
    return 'La description est trop longue (1000 max).';
  }
  return null;
}

String? validateRequiredDescription(String? value) {
  if ((value?.trim() ?? '').isEmpty) return 'Ajoute une description.';
  return validateOptionalDescription(value);
}

String? validateOfferAmount(String? value) {
  final amount = parsePrice(value);
  if (value == null || value.trim().isEmpty) return 'Indique ton offre.';
  if (amount == null) return 'L’offre doit être un nombre.';
  if (amount <= 0) return 'L’offre doit être supérieure à 0.';
  return null;
}

String? validateReviewComment(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Écris un commentaire.';
  if (text.length > 500) return 'Le commentaire est trop long (500 max).';
  return null;
}

String? validateReportDetails(String? value) {
  if ((value?.trim().length ?? 0) > 500) {
    return 'Les détails sont trop longs (500 max).';
  }
  return null;
}
