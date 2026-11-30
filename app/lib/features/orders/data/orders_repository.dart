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
    final now = DateTime.now();
    final date =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final response = await _dio.get<dynamic>(
      '/time-slots',
      queryParameters: {'date': date, 'availableOnly': true, 'limit': 100},
    );
    final payload = response.data is Map<String, dynamic>
        ? (response.data as Map<String, dynamic>)['data']
        : response.data;
    final raw = payload is Map<String, dynamic>
        ? payload['items'] as List<dynamic>? ?? const []
        : payload as List<dynamic>;
    return raw.map((item) {
      final json = item as Map<String, dynamic>;
      final capacity = (json['capacity'] as num?)?.toInt() ?? 0;
      final booked = (json['bookedCount'] as num?)?.toInt() ?? 0;
      return TimeSlot(
        id: '${json['_id'] ?? json['id']}',
        start: '${json['startTime'] ?? json['start'] ?? ''}',
        end: '${json['endTime'] ?? json['end'] ?? ''}',
        availablePlaces:
            (json['remaining'] as num?)?.toInt() ?? capacity - booked,
      );
    }).toList();
  }

  @override
  Future<List<StudentOrder>> getOrders() async {
    final response = await _dio.get<dynamic>('/orders/me');
    final payload = response.data is Map<String, dynamic>
        ? (response.data as Map<String, dynamic>)['data']
        : response.data;
    final raw = payload is Map<String, dynamic>
        ? payload['items'] ?? payload['orders']
        : payload;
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
    return _orderFromJson(
      data['order'] as Map<String, dynamic>? ?? data,
    ).copyWith(pickupTime: '${slot.start} – ${slot.end}');
  }

  @override
  Future<void> cancelOrder(String id) async {
    await _dio.patch<void>('/orders/$id/cancel');
  }

  StudentOrder _orderFromJson(Map<String, dynamic> json) {
    final rawLines =
        (json['items'] ?? json['lines'] ?? const []) as List<dynamic>;
    final lines = rawLines.map((item) {
      final row = item as Map<String, dynamic>;
      final nestedDish = row['dish'];
      final dishJson = nestedDish is Map<String, dynamic>
          ? nestedDish
          : {
              ...row,
              'id': row['dishId'] is String ? row['dishId'] : row['id'],
              'price': row['unitPrice'] ?? row['price'] ?? 0,
            };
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
    final slot = json['timeSlot'] as Map<String, dynamic>?;
    final deadline =
        DateTime.tryParse('${json['cancellationDeadline'] ?? ''}') ??
        _cancellationDeadline(slot, createdAt);
    final pickupTime = slot == null
        ? '${json['pickupTime'] ?? ''}'
        : '${slot['startTime'] ?? ''} – ${slot['endTime'] ?? ''}';
    return StudentOrder(
      id: '${json['_id'] ?? json['id']}',
      lines: lines,
      pickupTime: pickupTime,
      createdAt: createdAt,
      status: status,
      cancellationDeadline: deadline,
      isMock: false,
    );
  }

  DateTime _cancellationDeadline(
    Map<String, dynamic>? slot,
    DateTime fallback,
  ) {
    final date = slot?['date'];
    final start = slot?['startTime'];
    if (date is String && start is String) {
      final startAt = DateTime.tryParse('${date}T$start:00Z');
      if (startAt != null) return startAt.subtract(const Duration(minutes: 30));
    }
    return fallback;
  }
}

String ordersErrorMessage(Object error) =>
    error is DioException ? apiErrorMessage(error) : error.toString();
