/// Returns a French message when a seller response would violate the offer
/// state machine. The same invariant is enforced by Firestore Rules.
String? offerResponseError({
  required String offerStatus,
  required String listingStatus,
  required bool accepted,
}) {
  if (offerStatus != 'pending') {
    return 'Cette offre a déjà reçu une réponse.';
  }
  if (accepted && listingStatus != 'active') {
    return 'Cette annonce n’est plus disponible.';
  }
  return null;
}
