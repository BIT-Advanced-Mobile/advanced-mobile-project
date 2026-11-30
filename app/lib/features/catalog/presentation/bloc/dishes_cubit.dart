import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/dish.dart';
import '../../domain/dish_repository.dart';

class DishesState {
  const DishesState({this.dishes = const [], this.error});
  final List<Dish> dishes;
  final String? error;
}

class DishesCubit extends Cubit<DishesState> {
  DishesCubit(this._repo) : super(const DishesState());
  final DishRepository _repo;

  Future<void> load() => _run(() async {});

  Future<void> save(Dish dish) => _run(() => _repo.save(dish));

  Future<void> delete(String id) => _run(() => _repo.delete(id));

  /// Exécute l'action puis recharge la liste.
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      emit(DishesState(dishes: await _repo.getDishes()));
    } catch (_) {
      emit(DishesState(dishes: state.dishes, error: 'L\'opération a échoué'));
    }
  }
}
