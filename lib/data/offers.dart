// Offer functions: send an offer on a listing, and (for the seller)
// accept or refuse it. Stored in `offers/{offerId}`.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firestore_database.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/services/offer_status_rules.dart';

/// Listens to the offers I sent (as a buyer).
Stream<List<Offer>> watchSentOffers(String userId) =>
    _watchOffers('buyerId', userId);

/// Listens to the offers I received (as a seller).
Stream<List<Offer>> watchReceivedOffers(String userId) =>
    _watchOffers('sellerId', userId);

Stream<List<Offer>> _watchOffers(String field, String userId) {
  return nineachFirestore
      .collection('offers')
      .where(field, isEqualTo: userId)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => Offer.fromJson({...doc.data(), 'id': doc.id}, userId))
            .toList(),
      );
}

Future<void> sendOffer({
  required String listingId,
  required String listingTitle,
  required String sellerId,
  required double amount,
  required String message,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour envoyer une offre.');
  }
  if (user.uid == sellerId) {
    throw const AuthException(
      'Tu ne peux pas faire une offre sur ton annonce.',
    );
  }
  if (amount <= 0 || amount > 100000) {
    throw const AuthException('Le montant de l’offre est invalide.');
  }

  await nineachFirestore.collection('offers').add({
    'listingId': listingId,
    'listingTitle': listingTitle.trim(),
    'sellerId': sellerId,
    'buyerId': user.uid,
    'buyerName': displayNameOf(user),
    'amount': amount,
    'message': message.trim(),
    'status': 'pending',
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

Future<void> respondToOffer({
  required String offerId,
  required String listingId,
  required bool accepted,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour répondre à cette offre.');
  }

  final offer = nineachFirestore.collection('offers').doc(offerId);
  final listing = nineachFirestore.collection('listings').doc(listingId);
  await nineachFirestore.runTransaction((transaction) async {
    final offerSnapshot = await transaction.get(offer);
    final listingSnapshot = await transaction.get(listing);
    final offerData = offerSnapshot.data();
    final listingData = listingSnapshot.data();
    if (!offerSnapshot.exists ||
        !listingSnapshot.exists ||
        offerData == null ||
        listingData == null ||
        offerData['sellerId'] != user.uid ||
        offerData['listingId'] != listingId ||
        listingData['sellerId'] != user.uid) {
      throw const AuthException('Cette offre ne peut pas être traitée.');
    }
    final error = offerResponseError(
      offerStatus: offerData['status'] as String? ?? '',
      listingStatus: listingData['status'] as String? ?? '',
      accepted: accepted,
    );
    if (error != null) throw AuthException(error);

    transaction.update(offer, {
      'status': accepted ? 'accepted' : 'refused',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (accepted) {
      transaction.update(listing, {
        'status': 'reserved',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  });
}
