import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../domain/order.dart';
import '../../menu/domain/dish.dart';

abstract interface class OrdersRepository {
  Future<List<TimeSlot>> getTimeSlots();
  Future<List<StudentOrder>> getOrders();
  Future<StudentOrder> createOrder(List<OrderLine> lines, TimeSlot slot);
  Future<void> cancelOrder(String id);
}

class MockOrdersRepository implements OrdersRepository {
  final List<StudentOrder> _orders = [];

  @override
  Future<List<TimeSlot>> getTimeSlots() async => const [
    TimeSlot(id: 'slot-1', start: '11:30', end: '12:00', availablePlaces: 12),
    TimeSlot(id: 'slot-2', start: '12:00', end: '12:30', availablePlaces: 8),
    TimeSlot(id: 'slot-3', start: '12:30', end: '13:00', availablePlaces: 0),
    TimeSlot(id: 'slot-4', start: '13:00', end: '13:30', availablePlaces: 5),
  ];

  @override
  Future<List<StudentOrder>> getOrders() async => List.unmodifiable(_orders);

  @override
  Future<StudentOrder> createOrder(List<OrderLine> lines, TimeSlot slot) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final now = DateTime.now();
    final order = StudentOrder(
      id: 'CE-${now.millisecondsSinceEpoch.toString().substring(7)}',
      lines: List.unmodifiable(lines),
      pickupTime: '${slot.start} – ${slot.end}',
      createdAt: now,
      status: OrderStatus.received,
      cancellationDeadline: now.add(const Duration(minutes: 30)),
      isMock: true,
    );
    _orders.insert(0, order);
    return order;
  }

  @override
  Future<void> cancelOrder(String id) async {
    final index = _orders.indexWhere((order) => order.id == id);
    if (index < 0) throw StateError('Commande introuvable.');
    _orders[index] = _orders[index].copyWith(status: OrderStatus.cancelled);
  }
}

class ApiOrdersRepository implements OrdersRepository {
  ApiOrdersRepository(this._dio);
  final Dio _dio;

  @override
  Future<List<TimeSlot>> getTimeSlots() async {
    final response = await _dio.get<dynamic>('/time-slots');
    final payload = response.data is Map<String, dynamic>
        ? (response.data as Map<String, dynamic>)['data']
        : response.data;
    return (payload as List<dynamic>).map((item) {
      final json = item as Map<String, dynamic>;
      return TimeSlot(
        id: '${json['_id'] ?? json['id']}',
        start: '${json['startTime'] ?? json['start'] ?? ''}',
        end: '${json['endTime'] ?? json['end'] ?? ''}',
        availablePlaces:
            (json['availablePlaces'] ?? json['available'] ?? 0) as int,
      );
    }).toList();
  }

  @override
  Future<List<StudentOrder>> getOrders() async {
    final response = await _dio.get<dynamic>('/orders/me');
    final payload = response.data is Map<String, dynamic>
        ? (response.data as Map<String, dynamic>)['data']
        : response.data;
    final raw = payload is Map<String, dynamic> ? payload['orders'] : payload;
    return (raw as List<dynamic>)
        .map((item) => _orderFromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<StudentOrder> createOrder(List<OrderLine> lines, TimeSlot slot) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/orders',
      data: {
        'items': lines
            .map((line) => {'dishId': line.dish.id, 'quantity': line.quantity})
            .toList(),
        'timeSlotId': slot.id,
      },
    );
    final data =
        response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return _orderFromJson(data['order'] as Map<String, dynamic>? ?? data);
  }

  @override
  Future<void> cancelOrder(String id) async {
    await _dio.delete<void>('/orders/$id');
  }

  StudentOrder _orderFromJson(Map<String, dynamic> json) {
    final rawLines =
        (json['items'] ?? json['lines'] ?? const []) as List<dynamic>;
    final lines = rawLines.map((item) {
      final row = item as Map<String, dynamic>;
      final dishJson =
          row['dish'] as Map<String, dynamic>? ??
          row['dishId'] as Map<String, dynamic>? ??
          row;
      return OrderLine(
        dish: Dish.fromJson(dishJson),
        quantity: (row['quantity'] ?? 1) as int,
      );
    }).toList();
    final rawStatus = '${json['status'] ?? 'received'}'.toLowerCase();
    final status = switch (rawStatus) {
      'preparing' || 'en préparation' => OrderStatus.preparing,
      'ready' || 'prête' => OrderStatus.ready,
      'collected' || 'récupérée' => OrderStatus.collected,
      'cancelled' || 'annulée' => OrderStatus.cancelled,
      _ => OrderStatus.received,
    };
    final createdAt =
        DateTime.tryParse('${json['createdAt'] ?? ''}') ?? DateTime.now();
    final deadline =
        DateTime.tryParse('${json['cancellationDeadline'] ?? ''}') ??
        DateTime(createdAt.year, createdAt.month, createdAt.day, 10, 30);
    return StudentOrder(
      id: '${json['_id'] ?? json['id']}',
      lines: lines,
      pickupTime: '${json['pickupTime'] ?? json['timeSlot'] ?? ''}',
      createdAt: createdAt,
      status: status,
      cancellationDeadline: deadline,
      isMock: false,
    );
  }
}

String ordersErrorMessage(Object error) =>
    error is DioException ? apiErrorMessage(error) : error.toString();
