import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/dio_client.dart';
import '../domain/dish.dart';
import '../domain/menu_prices.dart';

abstract interface class MenuRepository {
  Future<List<Dish>> getCachedMenu();
  Future<List<Dish>> refreshMenu();
}

class MockMenuRepository implements MenuRepository {
  MockMenuRepository(this._preferences);
  final SharedPreferences _preferences;

  static const _menu = [
    Dish(
      id: 'plat-1',
      name: 'Riz gras',
      description: 'Riz mijoté aux légumes et aux épices du terroir.',
      price: MenuPrices.rizGras,
      imageAsset: 'assets/images/riz_gras.jpg',
      category: 'Spécialité burkinabè',
    ),
    Dish(
      id: 'plat-2',
      name: 'Riz au soumbala',
      description: 'Riz parfumé au soumbala, condiment traditionnel.',
      price: MenuPrices.rizSoumbala,
      imageAsset: 'assets/images/riz_soumbala.jpg',
      category: 'Saveur locale',
    ),
    Dish(
      id: 'plat-3',
      name: 'Riz sauce tomate',
      description: 'Riz à la tomate, relevé et cuisiné façon ouest-africaine.',
      price: MenuPrices.rizTomate,
      imageAsset: 'assets/images/riz_tomate.jpg',
      category: 'Menu du jour',
    ),
    Dish(
      id: 'plat-4',
      name: 'Attiéké',
      description: 'Semoule de manioc légère, accompagnée de poulet braisé.',
      price: MenuPrices.attieke,
      imageAsset: 'assets/images/attieke.jpg',
      category: 'Spécialité ivoirienne',
    ),
    Dish(
      id: 'plat-5',
      name: 'Poulet grillé',
      description: 'Poulet braisé aux épices, grillé à la façon burkinabè.',
      price: MenuPrices.pouletGrille,
      imageAsset: 'assets/images/poulet_braise.jpg',
      category: 'Spécialité burkinabè',
    ),
  ];

  static const _cacheKey = 'cached_menu_fcfa_v1';

  @override
  Future<List<Dish>> getCachedMenu() async {
    final cached = _preferences.getString(_cacheKey);
    if (cached == null) return const [];
    final list = jsonDecode(cached) as List<dynamic>;
    return list
        .map((item) => Dish.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Dish>> refreshMenu() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final encoded = _menu
        .map(
          (dish) => {
            'id': dish.id,
            'name': dish.name,
            'description': dish.description,
            'price': dish.price,
            'imageAsset': dish.imageAsset,
            'category': dish.category,
            'available': dish.available,
          },
        )
        .toList();
    await _preferences.setString(_cacheKey, jsonEncode(encoded));
    return _menu;
  }
}

class ApiMenuRepository implements MenuRepository {
  ApiMenuRepository(this._dio, this._preferences);
  final Dio _dio;
  final SharedPreferences _preferences;

  static const _cacheKey = 'cached_menu_fcfa_v1';

  @override
  Future<List<Dish>> getCachedMenu() async {
    final cached = _preferences.getString(_cacheKey);
    if (cached == null) return const [];
    final list = jsonDecode(cached) as List<dynamic>;
    return list
        .map((item) => Dish.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Dish>> refreshMenu() async {
    final response = await _dio.get<dynamic>('/menus');
    final payload = response.data is Map<String, dynamic>
        ? (response.data as Map<String, dynamic>)['data']
        : response.data;
    final menus = payload is Map<String, dynamic>
        ? payload['items'] as List<dynamic>? ?? const []
        : const [];
    final rawDishes = payload is List
        ? payload
        : payload is Map<String, dynamic> && payload['items'] is List
        ? menus.expand((menu) {
            final value = menu as Map<String, dynamic>;
            return value['dishes'] as List<dynamic>? ?? const [];
          }).toList()
        : payload is Map<String, dynamic>
        ? payload['dishes'] ?? payload['plats'] ?? const []
        : const [];
    final dishes = (rawDishes as List<dynamic>)
        .map((item) => Dish.fromJson(item as Map<String, dynamic>))
        .toList();
    await _preferences.setString(
      _cacheKey,
      jsonEncode(
        dishes
            .map(
              (dish) => {
                'id': dish.id,
                'name': dish.name,
                'description': dish.description,
                'price': dish.price,
                'imageAsset': dish.imageAsset,
                'category': dish.category,
                'available': dish.available,
              },
            )
            .toList(),
      ),
    );
    return dishes;
  }
}

String menuErrorMessage(Object error) => error is DioException
    ? apiErrorMessage(error)
    : 'Impossible de charger le menu.';
