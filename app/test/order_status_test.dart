import 'package:app/features/staff/domain/order.dart';
import 'package:app/features/staff/domain/order_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('les transitions suivent la section 6.1', () {
    expect(OrderStatus.received.next, OrderStatus.preparing);
    expect(OrderStatus.preparing.next, OrderStatus.ready);
    expect(OrderStatus.ready.next, OrderStatus.collected);
    expect(OrderStatus.collected.next, isNull);
    expect(OrderStatus.cancelled.next, isNull);
  });

  test('un saut de statut est refusé', () async {
    final repository = _TransitionRepository();
    await expectLater(
      repository.updateStatus('order-id', OrderStatus.ready),
      throwsStateError,
    );
  });
}

class _TransitionRepository implements OrderRepository {
  Order _order = const Order(
    id: 'order-id',
    studentName: 'Test',
    timeSlot: '12:00 - 12:30',
    items: [],
    totalAmount: 0,
    status: OrderStatus.received,
  );

  @override
  Future<List<Order>> getOrders() async => [_order];

  @override
  Future<Order> updateStatus(String id, OrderStatus status) async {
    if (_order.status.next != status) {
      throw StateError('Transition de statut invalide');
    }
    _order = _order.copyWith(status: status);
    return _order;
  }
}
