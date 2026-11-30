import 'package:equatable/equatable.dart';

import '../../menu/domain/dish.dart';

class TimeSlot extends Equatable {
  const TimeSlot({
    required this.id,
    required this.start,
    required this.end,
    required this.availablePlaces,
  });

  final String id;
  final String start;
  final String end;
  final int availablePlaces;

  @override
  List<Object> get props => [id, start, end, availablePlaces];
}

enum OrderStatus { received, preparing, ready, collected, cancelled }

extension OrderStatusLabel on OrderStatus {
  String get label => switch (this) {
    OrderStatus.received => 'Reçue',
    OrderStatus.preparing => 'En préparation',
    OrderStatus.ready => 'Prête',
    OrderStatus.collected => 'Récupérée',
    OrderStatus.cancelled => 'Annulée',
  };
}

class OrderLine extends Equatable {
  const OrderLine({required this.dish, required this.quantity});
  final Dish dish;
  final int quantity;

  @override
  List<Object> get props => [dish, quantity];
}

class StudentOrder extends Equatable {
  const StudentOrder({
    required this.id,
    required this.lines,
    required this.pickupTime,
    required this.createdAt,
    required this.status,
    required this.cancellationDeadline,
    required this.isMock,
  });

  final String id;
  final List<OrderLine> lines;
  final String pickupTime;
  final DateTime createdAt;
  final OrderStatus status;
  final DateTime cancellationDeadline;
  final bool isMock;

  double get total =>
      lines.fold(0, (sum, line) => sum + line.dish.price * line.quantity);
  bool get canCancel =>
      status == OrderStatus.received &&
      (isMock || DateTime.now().isBefore(cancellationDeadline));

  StudentOrder copyWith({OrderStatus? status, String? pickupTime}) =>
      StudentOrder(
        id: id,
        lines: lines,
        pickupTime: pickupTime ?? this.pickupTime,
        createdAt: createdAt,
        status: status ?? this.status,
        cancellationDeadline: cancellationDeadline,
        isMock: isMock,
      );

  @override
  List<Object> get props => [
    id,
    lines,
    pickupTime,
    createdAt,
    status,
    cancellationDeadline,
    isMock,
  ];
}
