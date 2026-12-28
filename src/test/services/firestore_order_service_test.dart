import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:takoq/services/firestore_order_service.dart';

void main() {
  group('FirestoreOrderService Tests', () {
    late FakeFirebaseFirestore fakeFirestore;
    late FirestoreOrderService service;

    const testItems = [
      {'name': 'Original Takoyaki', 'quantity': 2, 'price': 5.00},
    ];

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      service = FirestoreOrderService(firestore: fakeFirestore);
    });

    test('throws an error when the item list is empty', () async {
      expect(
        () => service.createOrder(items: []),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('stores a blank customer name as null', () async {
      await service.createOrder(customerName: '   ', items: testItems);

      final snapshot = await fakeFirestore.collection('orders').get();

      expect(snapshot.docs, hasLength(1));
      expect(snapshot.docs.first.data()['customerName'], isNull);
    });

    test('increases the queue number by 1', () async {
      final firstQueue = await service.createOrder(items: testItems);

      final secondQueue = await service.createOrder(items: testItems);

      expect(firstQueue, 1);
      expect(secondQueue, 2);
    });

    test('markReady updates the order status to READY', () async {
      await fakeFirestore.collection('orders').doc('test-order').set({
        'queueNumber': 1,
        'customerName': 'Alex',
        'status': 'PREPARING',
        'items': testItems,
      });

      await service.markReady('test-order');

      final updatedOrder = await fakeFirestore
          .collection('orders')
          .doc('test-order')
          .get();

      expect(updatedOrder.data()?['status'], 'READY');
    });
  });
}
