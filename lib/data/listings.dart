// Listing functions: read the active listings, and create, edit, sell or
// delete a listing. Stored in `listings/{listingId}`.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/services/listing_transition.dart';

/// Reads the active listings once (newest first).
Future<List<Listing>> fetchActiveListings() async {
  final snapshot = await nineachFirestore
      .collection('listings')
      .where('status', isEqualTo: 'active')
      .orderBy('publishedAt', descending: true)
      .limit(180)
      .get();

  return snapshot.docs
      .map((doc) => Listing.fromJson({...doc.data(), 'id': doc.id}))
      .toList();
}

/// Listens to the active listings: gives a new list each time one changes.
Stream<List<Listing>> watchActiveListings() {
  return nineachFirestore
      .collection('listings')
      .where('status', isEqualTo: 'active')
      .orderBy('publishedAt', descending: true)
      .limit(180)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => Listing.fromJson({...doc.data(), 'id': doc.id}))
            .toList(),
      );
}

Future<void> createListing({
  required String title,
  required String description,
  required double priceTnd,
  required String category,
  required ListingCondition condition,
  required String imageUrl,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour publier une annonce.');
  }

  // Chapitre 5 §4/§6: build the Dart model, then save its toJson() map.
  final listing = Listing(
    id: '',
    title: title,
    description: description,
    image: imageUrl,
    price: priceTnd,
    category: category,
    condition: condition,
    location: 'Campus',
    seller: UserProfile(
      id: user.uid,
      name: displayNameOf(user),
      initials: '',
      school: '',
      field: 'Membre 9ach',
      location: 'Campus',
    ),
  );
  await nineachFirestore.collection('listings').add({
    ...listing.toJson(),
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
  if (FirebaseAuth.instance.currentUser == null) {
    throw const AuthException('Connecte-toi pour modifier une annonce.');
  }
  if (title.trim().isEmpty ||
      description.trim().isEmpty ||
      priceTnd <= 0 ||
      priceTnd > 100000) {
    throw const AuthException('Vérifie le titre, la description et le prix.');
  }
  await nineachFirestore.collection('listings').doc(listingId).update({
    'title': title.trim(),
    'description': description.trim(),
    'priceTnd': priceTnd,
    'category': category,
    'condition': conditionToJson(condition),
    'imageUrl': imageUrl,
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

Future<void> markListingSold(String listingId) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour gérer cette annonce.');
  }
  final reference = nineachFirestore.collection('listings').doc(listingId);
  await nineachFirestore.runTransaction((transaction) async {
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
  if (FirebaseAuth.instance.currentUser == null) {
    throw const AuthException('Connecte-toi pour supprimer une annonce.');
  }
  await nineachFirestore.collection('listings').doc(listingId).delete();
}
