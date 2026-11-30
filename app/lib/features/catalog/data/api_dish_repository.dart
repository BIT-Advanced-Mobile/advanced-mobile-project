import 'package:dio/dio.dart';

import '../domain/dish.dart';
import '../domain/dish_repository.dart';

class ApiDishRepository implements DishRepository {
  ApiDishRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Dish>> getDishes() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/dishes',
      queryParameters: {'includeUnavailable': true, 'limit': 100},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .map((item) => _dishFromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> save(Dish dish) async {
    final body = {
      'name': dish.name,
      'description': dish.description,
      'price': dish.price,
      'imageUrl': dish.image,
      'isAvailable': dish.isAvailable,
    };
    if (dish.id.isEmpty) {
      await _dio.post<void>('/dishes', data: body);
    } else {
      await _dio.patch<void>('/dishes/${dish.id}', data: body);
    }
  }

  @override
  Future<void> delete(String id) async {
    await _dio.delete<void>('/dishes/$id');
  }

  Dish _dishFromJson(Map<String, dynamic> json) => Dish(
    id: '${json['id'] ?? json['_id'] ?? ''}',
    name: '${json['name'] ?? ''}',
    description: '${json['description'] ?? ''}',
    price: (json['price'] as num? ?? 0).toInt(),
    image: '${json['imageUrl'] ?? ''}',
    isAvailable: json['isAvailable'] as bool? ?? true,
  );
}
