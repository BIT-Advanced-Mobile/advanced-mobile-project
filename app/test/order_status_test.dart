import 'package:campuseats_app/features/staff/data/fake_order_repository.dart';
import 'package:campuseats_app/features/staff/domain/order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('les transitions suivent la section 6.1', () {
    expect(OrderStatus.received.next, OrderStatus.preparing);
    expect(OrderStatus.preparing.next, OrderStatus.ready);
    expect(OrderStatus.ready.next, OrderStatus.collected);
    expect(OrderStatus.collected.next, isNull);
    expect(OrderStatus.cancelled.next, isNull);
  });

  test('un saut de statut est refusé', () {
    expect(
      FakeOrderRepository().updateStatus('CMD-001', OrderStatus.ready),
      throwsStateError,
    );
  });
}
