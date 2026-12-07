import 'package:cloud_firestore/cloud_firestore.dart';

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
