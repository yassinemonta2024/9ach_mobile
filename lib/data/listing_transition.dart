/// Returns an explanation when a seller attempts an invalid final-sale state.
/// Firestore Rules still enforce ownership and field integrity.
String? listingStatusChangeError({
  required String current,
  required String next,
}) {
  if (next != 'sold') return 'Statut de destination invalide.';
  if (current != 'active' && current != 'reserved') {
    return 'Cette annonce ne peut plus être marquée comme vendue.';
  }
  return null;
}
