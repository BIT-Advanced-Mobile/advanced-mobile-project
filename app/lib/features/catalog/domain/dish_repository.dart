import 'dish.dart';

abstract class DishRepository {
  Future<List<Dish>> getDishes();

  /// Crée le plat si son id est vide, sinon le modifie.
  Future<void> save(Dish dish);
  Future<void> delete(String id);
}
