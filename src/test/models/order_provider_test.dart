import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:takoq/providers/order_provider.dart';
import 'package:takoq/models/order.dart';

void main() {
  group('Order Provider Tests', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('starts with an empty order list', () {
      final orders = container.read(orderListProvider);

      expect(orders, isEmpty);
    });

    test('creates an order with the next queue number', () {
      final notifier = container.read(orderListProvider.notifier);

      notifier.createOrder(customerName: 'Alex');
      notifier.createOrder(customerName: 'Jamie');

      final orders = container.read(orderListProvider);

      expect(orders.length, 2);
      expect(orders[0].queueNumber, '001');
      expect(orders[1].queueNumber, '002');
    });

    test('trims customer name when creating an order', () {
      final notifier = container.read(orderListProvider.notifier);

      notifier.createOrder(customerName: '  Alex  ');

      final orders = container.read(orderListProvider);

      expect(orders.first.customerName, 'Alex');
    });

    test('stores blank customer name as null', () {
      final notifier = container.read(orderListProvider.notifier);

      notifier.createOrder(customerName: '   ');

      final orders = container.read(orderListProvider);

      expect(orders.first.customerName, isNull);
    });

    test('creates new orders with preparing status', () {
      final notifier = container.read(orderListProvider.notifier);

      notifier.createOrder();

      final orders = container.read(orderListProvider);

      expect(orders.first.status, OrderStatus.preparing);
    });

    test('marks the selected order as ready', () {
      final notifier = container.read(orderListProvider.notifier);

      notifier.createOrder(customerName: 'Alex');

      final orderId = container.read(orderListProvider).first.id;

      notifier.markReady(orderId);

      final orders = container.read(orderListProvider);

      expect(orders.first.status, OrderStatus.readyForPickup);
    });
  });
}
