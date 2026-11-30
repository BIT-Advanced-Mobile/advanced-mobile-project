import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../menu/domain/dish.dart';
import '../../orders/domain/order.dart';

class CartState extends Equatable {
  const CartState({this.lines = const []});

  final List<OrderLine> lines;
  double get total =>
      lines.fold(0, (sum, line) => sum + line.dish.price * line.quantity);
  int get itemCount => lines.fold(0, (sum, line) => sum + line.quantity);

  @override
  List<Object> get props => [lines];
}

class CartCubit extends Cubit<CartState> {
  CartCubit() : super(const CartState());

  void add(Dish dish) {
    if (!dish.available) return;
    final lines = [...state.lines];
    final index = lines.indexWhere((line) => line.dish.id == dish.id);
    if (index == -1) {
      lines.add(OrderLine(dish: dish, quantity: 1));
    } else {
      final current = lines[index];
      lines[index] = OrderLine(dish: dish, quantity: current.quantity + 1);
    }
    emit(CartState(lines: List.unmodifiable(lines)));
  }

  void increment(String dishId) {
    final lines = state.lines
        .map(
          (line) => line.dish.id == dishId
              ? OrderLine(dish: line.dish, quantity: line.quantity + 1)
              : line,
        )
        .toList();
    emit(CartState(lines: List.unmodifiable(lines)));
  }

  void decrement(String dishId) {
    final lines = state.lines
        .map(
          (line) => line.dish.id == dishId
              ? OrderLine(dish: line.dish, quantity: line.quantity - 1)
              : line,
        )
        .where((line) => line.quantity > 0)
        .toList();
    emit(CartState(lines: List.unmodifiable(lines)));
  }

  void remove(String dishId) {
    emit(
      CartState(
        lines: List.unmodifiable(
          state.lines.where((line) => line.dish.id != dishId),
        ),
      ),
    );
  }

  void clear() => emit(const CartState());
}
