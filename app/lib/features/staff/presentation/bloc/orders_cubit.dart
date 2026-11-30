import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/order.dart';
import '../../domain/order_repository.dart';

class OrdersState {
  const OrdersState({
    this.orders = const [],
    this.query = '',
    this.slot,
    this.loading = false,
    this.error,
  });

  final List<Order> orders;
  final String query;
  final String? slot; // null = tous les créneaux
  final bool loading;
  final String? error;

  List<Order> get visible {
    final q = query.trim().toLowerCase();
    return orders
        .where(
          (o) =>
              (slot == null || o.timeSlot == slot) &&
              (o.id.toLowerCase().contains(q) ||
                  o.studentName.toLowerCase().contains(q)),
        )
        .toList();
  }

  List<String> get slots =>
      orders.map((o) => o.timeSlot).toSet().toList()..sort();

  int count(OrderStatus s) => orders.where((o) => o.status == s).length;

  /// `error` est effacé à chaque nouvel état s'il n'est pas fourni.
  OrdersState copyWith({
    List<Order>? orders,
    String? query,
    String? Function()? slot,
    bool? loading,
    String? error,
  }) => OrdersState(
    orders: orders ?? this.orders,
    query: query ?? this.query,
    slot: slot != null ? slot() : this.slot,
    loading: loading ?? this.loading,
    error: error,
  );
}

class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit(this._repo) : super(const OrdersState());
  final OrderRepository _repo;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final orders = await _repo.getOrders();
      emit(state.copyWith(orders: orders, loading: false));
    } catch (_) {
      emit(
        state.copyWith(
          loading: false,
          error: 'Impossible de charger les commandes',
        ),
      );
    }
  }

  void search(String q) => emit(state.copyWith(query: q));

  void filterSlot(String? s) => emit(state.copyWith(slot: () => s));

  Future<void> advance(Order order) async {
    final next = order.status.next;
    if (next == null) return;
    try {
      final updated = await _repo.updateStatus(order.id, next);
      emit(
        state.copyWith(
          orders: [
            for (final o in state.orders) o.id == updated.id ? updated : o,
          ],
        ),
      );
    } catch (_) {
      emit(state.copyWith(error: 'Le statut n\'a pas pu être modifié'));
    }
  }
}
