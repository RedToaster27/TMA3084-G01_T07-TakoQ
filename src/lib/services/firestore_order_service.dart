import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreOrderService {
  FirestoreOrderService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<int> createOrder({
    String? customerName,
    required List<Map<String, dynamic>> items,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('An order must contain at least one item.');
    }

    final counterRef = _firestore.collection('counters').doc('queue');

    final orderRef = _firestore.collection('orders').doc();

    return _firestore.runTransaction<int>((transaction) async {
      final counterSnapshot = await transaction.get(counterRef);

      final current = counterSnapshot.data()?['current'] as int? ?? 0;
      final nextQueueNumber = current + 1;

      transaction.set(counterRef, {'current': nextQueueNumber});

      transaction.set(orderRef, {
        'queueNumber': nextQueueNumber,
        'customerName': customerName?.trim().isEmpty ?? true
            ? null
            : customerName!.trim(),
        'status': 'PREPARING',
        'createdAt': FieldValue.serverTimestamp(),
        'items': items,
      });

      return nextQueueNumber;
    });
  }

  /// Live preparing orders for Kitchen.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchPreparingOrders() {
    return _firestore
        .collection('orders')
        .where('status', isEqualTo: 'PREPARING')
        .snapshots();
  }

  /// Kitchen action: PREPARING to READY.
  Future<void> markReady(String orderId) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': 'READY',
      'readyAt': FieldValue.serverTimestamp(),
    });
  }
}