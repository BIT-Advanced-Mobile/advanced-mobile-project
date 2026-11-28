import '../domain/dish.dart';
import '../domain/dish_repository.dart';

class FakeDishRepository implements DishRepository {
  final List<Dish> _dishes = [
    const Dish(
      id: 'dish-1',
      name: 'Riz au poulet',
      description: 'Riz accompagné de poulet',
      price: 1500,
    ),
    const Dish(
      id: 'dish-2',
      name: 'Spaghetti',
      description: 'Spaghetti à la sauce tomate',
      price: 1000,
    ),
  ];
  int _nextId = 3;

  @override
  Future<List<Dish>> getDishes() async => List.of(_dishes);

  @override
  Future<void> save(Dish dish) async {
    if (dish.id.isEmpty) {
      _dishes.add(dish.copyWith(id: 'dish-${_nextId++}'));
      return;
    }
    final i = _dishes.indexWhere((d) => d.id == dish.id);
    if (i < 0) throw StateError('Plat introuvable');
    _dishes[i] = dish;
  }

  @override
  Future<void> delete(String id) async =>
      _dishes.removeWhere((d) => d.id == id);
}
