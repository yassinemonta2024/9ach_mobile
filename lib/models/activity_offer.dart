import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityOffer {
  const ActivityOffer({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.sellerId,
    required this.sellerName,
    required this.amount,
    required this.status,
    required this.createdAt,
    required this.received,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String sellerId;
  final String sellerName;
  final double amount;
  final String status;
  final DateTime createdAt;
  final bool received;

  factory ActivityOffer.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
    String currentUserId,
  ) {
    final data = document.data()!;
    return ActivityOffer(
      id: document.id,
      listingId: data['listingId'] as String? ?? '',
      listingTitle: data['listingTitle'] as String? ?? 'Annonce',
      sellerId: data['sellerId'] as String? ?? '',
      sellerName: data['sellerName'] as String? ?? 'Vendeur 9ach',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      status: data['status'] as String? ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0),
      received: data['sellerId'] == currentUserId,
    );
  }
}
