import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/data/listing_transition.dart';
import 'package:nineach/data/offer_transition.dart';
import 'package:nineach/models/marketplace_models.dart';

class MarketplaceWriteRepository {
  MarketplaceWriteRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? nineachFirestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<void> createListing({
    required String title,
    required String description,
    required double priceTnd,
    required String category,
    required ListingCondition condition,
    required String imageUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Connecte-toi pour publier une annonce.');
    }

    final conditionText = switch (condition) {
      ListingCondition.newItem => 'Neuf',
      ListingCondition.veryGood => 'Très bon état',
      ListingCondition.good => 'Bon état',
      ListingCondition.used => 'Utilisé',
    };
    await _firestore.collection('listings').add({
      'title': title.trim(),
      'description': description.trim(),
      'imageUrl': imageUrl,
      'priceTnd': priceTnd,
      'category': category,
      'condition': conditionText,
      'sellerId': user.uid,
      'sellerName': user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Membre 9ach',
      'sellerField': 'Membre 9ach',
      'location': 'Campus',
      'status': 'active',
      'publishedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateListing({
    required String listingId,
    required String title,
    required String description,
    required double priceTnd,
    required String category,
    required ListingCondition condition,
    required String imageUrl,
  }) async {
    if (_auth.currentUser == null) {
      throw const AuthException('Connecte-toi pour modifier une annonce.');
    }
    if (title.trim().isEmpty || description.trim().isEmpty ||
        priceTnd <= 0 || priceTnd > 100000) {
      throw const AuthException('Vérifie le titre, la description et le prix.');
    }
    final conditionText = switch (condition) {
      ListingCondition.newItem => 'Neuf',
      ListingCondition.veryGood => 'Très bon état',
      ListingCondition.good => 'Bon état',
      ListingCondition.used => 'Utilisé',
    };
    await _firestore.collection('listings').doc(listingId).update({
      'title': title.trim(),
      'description': description.trim(),
      'priceTnd': priceTnd,
      'category': category,
      'condition': conditionText,
      'imageUrl': imageUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markListingSold(String listingId) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Connecte-toi pour gérer cette annonce.');
    }
    final reference = _firestore.collection('listings').doc(listingId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      final data = snapshot.data();
      if (!snapshot.exists || data == null || data['sellerId'] != user.uid) {
        throw const AuthException('Cette annonce ne t’appartient pas.');
      }
      final error = listingStatusChangeError(
        current: data['status'] as String? ?? '',
        next: 'sold',
      );
      if (error != null) throw AuthException(error);
      transaction.update(reference, {
        'status': 'sold',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> deleteListing(String listingId) async {
    if (_auth.currentUser == null) {
      throw const AuthException('Connecte-toi pour supprimer une annonce.');
    }
    await _firestore.collection('listings').doc(listingId).delete();
  }

  Future<void> sendOffer({
    required String listingId,
    required String listingTitle,
    required String sellerId,
    required double amount,
    required String message,
  }) async {
    final user = _auth.currentUser;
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

    await _firestore.collection('offers').add({
      'listingId': listingId,
      'listingTitle': listingTitle.trim(),
      'sellerId': sellerId,
      'buyerId': user.uid,
      'buyerName': user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Membre 9ach',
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
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Connecte-toi pour répondre à cette offre.');
    }

    final offer = _firestore.collection('offers').doc(offerId);
    final listing = _firestore.collection('listings').doc(listingId);
    await _firestore.runTransaction((transaction) async {
      final offerSnapshot = await transaction.get(offer);
      final listingSnapshot = await transaction.get(listing);
      final offerData = offerSnapshot.data();
      final listingData = listingSnapshot.data();
      if (!offerSnapshot.exists || !listingSnapshot.exists ||
          offerData == null || listingData == null ||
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
}

class IncomingOffer {
  const IncomingOffer({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.buyerName,
    required this.amount,
    required this.message,
    required this.status,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String buyerName;
  final double amount;
  final String message;
  final String status;

  factory IncomingOffer.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return IncomingOffer(
      id: doc.id,
      listingId: data['listingId'] as String,
      listingTitle: data['listingTitle'] as String? ?? 'Annonce',
      buyerName: data['buyerName'] as String? ?? 'Membre 9ach',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      message: data['message'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
    );
  }
}
