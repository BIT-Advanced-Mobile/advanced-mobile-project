import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cart/presentation/cart_cubit.dart';
import '../data/orders_repository.dart';
import '../domain/order.dart';

sealed class OrdersEvent extends Equatable {
  const OrdersEvent();
  @override
  List<Object?> get props => [];
}

class LoadOrders extends OrdersEvent {
  const LoadOrders();
}

class PlaceOrder extends OrdersEvent {
  const PlaceOrder(this.cart, this.slot);
  final CartCubit cart;
  final TimeSlot slot;
  @override
  List<Object> get props => [cart.state, slot];
}

class CancelOrder extends OrdersEvent {
  const CancelOrder(this.id);
  final String id;
  @override
  List<Object> get props => [id];
}

class OrdersState extends Equatable {
  const OrdersState({
    this.loading = false,
    this.submitting = false,
    this.orders = const [],
    this.slots = const [],
    this.error,
    this.message,
  });

  final bool loading;
  final bool submitting;
  final List<StudentOrder> orders;
  final List<TimeSlot> slots;
  final String? error;
  final String? message;

  @override
  List<Object?> get props => [
    loading,
    submitting,
    orders,
    slots,
    error,
    message,
  ];
}

class OrdersBloc extends Bloc<OrdersEvent, OrdersState> {
  OrdersBloc(this._repository) : super(const OrdersState()) {
    on<LoadOrders>(_load);
    on<PlaceOrder>(_place, transformer: droppable());
    on<CancelOrder>(_cancel);
  }

  final OrdersRepository _repository;

  Future<void> _load(LoadOrders event, Emitter<OrdersState> emit) async {
    emit(OrdersState(loading: true, orders: state.orders, slots: state.slots));
    try {
      final results = await Future.wait([
        _repository.getOrders(),
        _repository.getTimeSlots(),
      ]);
      emit(
        OrdersState(
          orders: results[0] as List<StudentOrder>,
          slots: results[1] as List<TimeSlot>,
        ),
      );
    } catch (error) {
      emit(
        OrdersState(
          orders: state.orders,
          slots: state.slots,
          error: ordersErrorMessage(error),
        ),
      );
    }
  }

  Future<void> _place(PlaceOrder event, Emitter<OrdersState> emit) async {
    if (event.cart.state.lines.isEmpty) {
      emit(
        OrdersState(
          orders: state.orders,
          slots: state.slots,
          error: 'Votre panier est vide.',
        ),
      );
      return;
    }
    emit(
      OrdersState(submitting: true, orders: state.orders, slots: state.slots),
    );
    try {
      final created = await _repository.createOrder(
        event.cart.state.lines,
        event.slot,
      );
      event.cart.clear();
      emit(
        OrdersState(
          orders: [created, ...state.orders],
          slots: state.slots,
          message: created.isMock
              ? 'Commande simulée avec succès (mode démonstration).'
              : 'Votre commande est confirmée !',
        ),
      );
    } catch (error) {
      emit(
        OrdersState(
          orders: state.orders,
          slots: state.slots,
          error: ordersErrorMessage(error),
        ),
      );
    }
  }

  Future<void> _cancel(CancelOrder event, Emitter<OrdersState> emit) async {
    final order = state.orders.where((item) => item.id == event.id).firstOrNull;
    if (order == null || !order.canCancel) {
      emit(
        OrdersState(
          orders: state.orders,
          slots: state.slots,
          error: 'Cette commande ne peut plus être annulée.',
        ),
      );
      return;
    }
    final previous = state.orders;
    final optimistic = order.copyWith(status: OrderStatus.cancelled);
    final updated = previous
        .map((item) => item.id == event.id ? optimistic : item)
        .toList();
    emit(
      OrdersState(
        orders: updated,
        slots: state.slots,
        message: 'Commande annulée.',
      ),
    );
    try {
      await _repository.cancelOrder(event.id);
    } catch (error) {
      emit(
        OrdersState(
          orders: previous,
          slots: state.slots,
          error: ordersErrorMessage(error),
        ),
      );
    }
  }
}
