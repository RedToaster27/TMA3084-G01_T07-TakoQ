import 'package:flutter_test/flutter_test.dart';
import 'package:takoq/models/order.dart';

void main() {
  group('Order Model Tests', () {
    test('creates an order with required information', () {
      const order = Order(
        id: 'order-001',
        queueNumber: '001',
        customerName: 'Ryea',
        status: OrderStatus.preparing,
      );

      expect(order.id, 'order-001');
      expect(order.queueNumber, '001');
      expect(order.customerName, 'Ryea');
      expect(order.status, OrderStatus.preparing);
    });

    test('allows a blank customer name as null', () {
      const order = Order(
        id: 'order-002',
        queueNumber: '002',
        status: OrderStatus.preparing,
      );

      expect(order.customerName, isNull);
    });

    test('copyWith updates the order status', () {
      const order = Order(
        id: 'order-003',
        queueNumber: '003',
        customerName: 'Alex',
        status: OrderStatus.preparing,
      );

      final updatedOrder = order.copyWith(status: OrderStatus.readyForPickup);

      expect(updatedOrder.status, OrderStatus.readyForPickup);
      expect(updatedOrder.id, order.id);
      expect(updatedOrder.queueNumber, order.queueNumber);
      expect(updatedOrder.customerName, order.customerName);
    });

    test('copyWith preserves status when no new status is provided', () {
      const order = Order(
        id: 'order-004',
        queueNumber: '004',
        status: OrderStatus.preparing,
      );

      final updatedOrder = order.copyWith();

      expect(updatedOrder.status, OrderStatus.preparing);
    });
  });
}
