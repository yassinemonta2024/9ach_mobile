// Listing functions: read the active listings, and create, edit, sell or
// delete a listing. Stored in `listings/{listingId}`.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firestore_database.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/services/listing_status_rules.dart';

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

/// Reads one listing (any status), or null if it was deleted.
Future<Listing?> fetchListing(String listingId) async {
  final doc = await nineachFirestore
      .collection('listings')
      .doc(listingId)
      .get();
  final data = doc.data();
  return data == null ? null : Listing.fromJson({...data, 'id': doc.id});
}

/// Listens to one listing, e.g. to show "Réservé" / "Vendu" live in a chat.
Stream<Listing?> watchListing(String listingId) {
  return nineachFirestore.collection('listings').doc(listingId).snapshots().map(
    (doc) {
      final data = doc.data();
      return data == null ? null : Listing.fromJson({...data, 'id': doc.id});
    },
  );
}

/// Publishes a listing, or keeps it as a draft when [asDraft] is true.
/// [imageUrls] holds 1 to 5 photos; the first one is the cover.
Future<void> createListing({
  required String title,
  required String description,
  required double priceTnd,
  required String category,
  required ListingCondition condition,
  required List<String> imageUrls,
  String location = '',
  bool asDraft = false,
}) async {
  if (imageUrls.isEmpty || imageUrls.length > Listing.maxListingPhotos) {
    throw const AuthException('Ajoute entre 1 et 5 photos.');
  }
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour publier une annonce.');
  }

  // The seller's field and location come from their public profile.
  final profile =
      (await nineachFirestore.collection('publicProfiles').doc(user.uid).get())
          .data();
  String fromProfile(String key) {
    final value = profile?[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
    throw const AuthException(
      'Complète ton profil (filière et localisation) avant de publier.',
    );
  }

  // The meeting place typed in the form, or the profile's location.
  final place = location.trim().isNotEmpty
      ? location.trim()
      : fromProfile('location');
  if (place.length > 120) {
    throw const AuthException('Localisation : 120 caractères maximum.');
  }
  // Optional: older profiles may have none; the listing is then only shown
  // under "Tous les établissements".
  final school = profile?['school'];

  // Chapitre 5 §4/§6: build the Dart model, then save its toJson() map.
  final listing = Listing(
    id: '',
    title: title,
    description: description,
    image: imageUrls.first,
    images: imageUrls,
    status: asDraft ? ListingStatus.draft : ListingStatus.active,
    price: priceTnd,
    category: category,
    condition: condition,
    location: place,
    seller: UserProfile(
      id: user.uid,
      name: displayNameOf(user),
      initials: '',
      school: school is String ? school.trim() : '',
      field: fromProfile('field'),
      location: place,
    ),
  );
  await nineachFirestore.collection('listings').add({
    ...listing.toJson(),
    'publishedAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

/// Saves the seller's changes. When the price goes down, the old price is
/// kept in `previousPriceTnd`: the card shows « Prix baissé » and buyers who
/// saved the listing get a notification. A price going back up clears it.
Future<void> updateListing({
  required String listingId,
  required String title,
  required String description,
  required double priceTnd,
  required double currentPriceTnd,
  required String category,
  required ListingCondition condition,
  required List<String> imageUrls,
  String location = '',
}) async {
  if (FirebaseAuth.instance.currentUser == null) {
    throw const AuthException('Connecte-toi pour modifier une annonce.');
  }
  if (location.trim().length > 120) {
    throw const AuthException('Localisation : 120 caractères maximum.');
  }
  if (title.trim().isEmpty ||
      description.trim().isEmpty ||
      priceTnd <= 0 ||
      priceTnd > 100000) {
    throw const AuthException('Vérifie le titre, la description et le prix.');
  }
  if (imageUrls.isEmpty || imageUrls.length > Listing.maxListingPhotos) {
    throw const AuthException('Garde entre 1 et 5 photos.');
  }
  await nineachFirestore.collection('listings').doc(listingId).update({
    'title': title.trim(),
    'description': description.trim(),
    'priceTnd': priceTnd,
    'category': category,
    'condition': conditionToJson(condition),
    'imageUrl': imageUrls.first,
    'imageUrls': imageUrls,
    if (location.trim().isNotEmpty) 'location': location.trim(),
    if (priceTnd < currentPriceTnd) 'previousPriceTnd': currentPriceTnd,
    if (priceTnd > currentPriceTnd) 'previousPriceTnd': FieldValue.delete(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

/// Puts a draft online, dated today so it appears first in the feed.
Future<void> publishDraft(String listingId) async {
  if (FirebaseAuth.instance.currentUser == null) {
    throw const AuthException('Connecte-toi pour publier une annonce.');
  }
  await nineachFirestore.collection('listings').doc(listingId).update({
    'status': 'active',
    'publishedAt': FieldValue.serverTimestamp(),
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
