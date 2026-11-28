import '../domain/order.dart';
import '../domain/order_repository.dart';

/// Données fictives, à remplacer par l'implémentation Dio.
class FakeOrderRepository implements OrderRepository {
  final List<Order> _orders = [
    const Order(
      id: 'CMD-001',
      studentName: 'Jean Dupont',
      timeSlot: '12:00 - 12:30',
      items: [OrderItem('Riz au poulet', 2, 1500)],
      totalAmount: 3000,
      status: OrderStatus.received,
    ),
    const Order(
      id: 'CMD-002',
      studentName: 'Awa Traoré',
      timeSlot: '12:00 - 12:30',
      items: [OrderItem('Spaghetti', 1, 1000), OrderItem('Jus', 1, 500)],
      totalAmount: 1500,
      status: OrderStatus.preparing,
    ),
    const Order(
      id: 'CMD-003',
      studentName: 'Moussa Koné',
      timeSlot: '12:30 - 13:00',
      items: [OrderItem('Riz au poulet', 1, 1500)],
      totalAmount: 1500,
      status: OrderStatus.ready,
    ),
  ];

  @override
  Future<List<Order>> getOrders() async => List.of(_orders);

  @override
  Future<Order> updateStatus(String id, OrderStatus status) async {
    final i = _orders.indexWhere((o) => o.id == id);
    if (i < 0) throw StateError('Commande introuvable');
    if (_orders[i].status.next != status) {
      throw StateError('Changement de statut interdit');
    }
    return _orders[i] = _orders[i].copyWith(status: status);
  }
}
