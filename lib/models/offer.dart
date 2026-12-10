import 'package:cloud_firestore/cloud_firestore.dart';

class Offer {
  const Offer({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.sellerId,
    required this.sellerName,
    required this.buyerId,
    required this.buyerName,
    required this.amount,
    required this.message,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.received,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String sellerId;
  final String sellerName;
  final String buyerId;
  final String buyerName;
  final double amount;
  final String message;
  final String status;
  final DateTime createdAt;

  /// When the seller accepted / refused (same as createdAt while pending).
  final DateTime updatedAt;

  /// True if I am the seller (the offer was sent to me).
  final bool received;

  /// Chapitre 5 §4: JSON map -> Dart object. Firestore gives the map
  /// (`doc.data()`); the document id is added under `id`.
  factory Offer.fromJson(Map<String, dynamic> data, String currentUserId) {
    return Offer(
      id: data['id'] as String? ?? '',
      listingId: data['listingId'] as String? ?? '',
      listingTitle: data['listingTitle'] as String? ?? 'Annonce',
      sellerId: data['sellerId'] as String? ?? '',
      sellerName: data['sellerName'] as String? ?? 'Vendeur 9ach',
      buyerId: data['buyerId'] as String? ?? '',
      buyerName: data['buyerName'] as String? ?? 'Membre 9ach',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      message: data['message'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime(0),
      received: data['sellerId'] == currentUserId,
    );
  }
}
