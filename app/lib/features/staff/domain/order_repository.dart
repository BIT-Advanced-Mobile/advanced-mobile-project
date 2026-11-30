import 'order.dart';

abstract class OrderRepository {
  Future<List<Order>> getOrders();
  Future<Order> updateStatus(String id, OrderStatus status);
}
