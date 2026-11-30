import 'package:dio/dio.dart';

import '../domain/order.dart';
import '../domain/order_repository.dart';

class ApiStaffOrderRepository implements OrderRepository {
  ApiStaffOrderRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Order>> getOrders() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/staff/orders',
      queryParameters: {'limit': 100},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .map((item) => _orderFromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Order> updateStatus(String id, OrderStatus status) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/staff/orders/$id/status',
      data: {'status': status.name},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? {};
    return _orderFromJson(data);
  }

  Order _orderFromJson(Map<String, dynamic> json) {
    final student = json['student'] as Map<String, dynamic>? ?? {};
    final slot = json['timeSlot'] as Map<String, dynamic>? ?? {};
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final status = OrderStatus.values.firstWhere(
      (value) => value.name == json['status'],
      orElse: () => OrderStatus.received,
    );
    return Order(
      id: '${json['id'] ?? json['_id'] ?? ''}',
      studentName: '${student['name'] ?? student['email'] ?? 'Étudiant'}',
      timeSlot: '${slot['startTime'] ?? ''} - ${slot['endTime'] ?? ''}',
      items: rawItems.map((value) {
        final item = value as Map<String, dynamic>;
        return OrderItem(
          '${item['name'] ?? 'Plat'}',
          (item['quantity'] as num? ?? 0).toInt(),
          (item['unitPrice'] as num? ?? 0).toInt(),
        );
      }).toList(),
      totalAmount: (json['totalAmount'] as num? ?? 0).toInt(),
      status: status,
    );
  }
}
