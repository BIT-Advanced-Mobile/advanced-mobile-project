import 'package:app/features/cart/presentation/cart_cubit.dart';
import 'package:app/features/menu/domain/dish.dart';
import 'package:app/features/orders/data/orders_repository.dart';
import 'package:app/features/orders/domain/order.dart';
import 'package:app/features/orders/presentation/orders_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

const dish = Dish(
  id: 'test-dish',
  name: 'Plat test',
  description: 'Un repas de test.',
  price: 7.5,
  imageAsset: 'assets/images/riz_gras.jpg',
  category: 'Test',
);

void main() {
  group('CartCubit', () {
    blocTest<CartCubit, CartState>(
      'adds, increments and removes a dish at quantity zero',
      build: CartCubit.new,
      act: (cubit) {
        cubit
          ..add(dish)
          ..add(dish)
          ..decrement(dish.id)
          ..decrement(dish.id);
      },
      expect: () => [
        CartState(lines: const [OrderLine(dish: dish, quantity: 1)]),
        CartState(lines: const [OrderLine(dish: dish, quantity: 2)]),
        CartState(lines: const [OrderLine(dish: dish, quantity: 1)]),
        const CartState(),
      ],
    );

    blocTest<CartCubit, CartState>(
      'does not add an unavailable dish',
      build: CartCubit.new,
      act: (cubit) => cubit.add(
        const Dish(
          id: 'unavailable',
          name: 'Indisponible',
          description: '',
          price: 1,
          imageAsset: 'assets/images/riz_gras.jpg',
          category: 'Test',
          available: false,
        ),
      ),
      expect: () => <CartState>[],
    );
  });

  blocTest<OrdersBloc, OrdersState>(
    'drops duplicate order submissions while one is in progress',
    build: () => OrdersBloc(MockOrdersRepository()),
    act: (bloc) {
      final cart = CartCubit()..add(dish);
      const slot = TimeSlot(
        id: 'slot',
        start: '12:00',
        end: '12:30',
        availablePlaces: 4,
      );
      bloc
        ..add(PlaceOrder(cart, slot))
        ..add(PlaceOrder(cart, slot));
    },
    wait: const Duration(milliseconds: 550),
    expect: () => [
      isA<OrdersState>().having(
        (state) => state.submitting,
        'submitting',
        true,
      ),
      isA<OrdersState>()
          .having((state) => state.orders.length, 'orders', 1)
          .having((state) => state.message, 'message', contains('simulée')),
    ],
  );
}
