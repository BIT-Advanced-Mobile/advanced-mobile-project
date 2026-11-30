import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/auth_cubit.dart';
import '../../features/admin/data/users_repository.dart';
import '../../features/admin/presentation/users_cubit.dart';
import '../../features/cart/presentation/cart_cubit.dart';
import '../../features/catalog/data/api_dish_repository.dart';
import '../../features/catalog/domain/dish_repository.dart';
import '../../features/catalog/presentation/bloc/dishes_cubit.dart';
import '../../features/menu/data/menu_repository.dart';
import '../../features/menu/presentation/menu_cubit.dart';
import '../../features/orders/data/orders_repository.dart';
import '../../features/orders/presentation/orders_bloc.dart';
import '../../features/staff/data/api_order_repository.dart';
import '../../features/staff/data/api_planning_repository.dart';
import '../../features/staff/domain/order_repository.dart';
import '../../features/staff/domain/planning_repository.dart';
import '../../features/staff/presentation/bloc/orders_cubit.dart';
import '../../features/staff/presentation/bloc/planning_cubit.dart';
import '../constants/app_config.dart';
import '../network/dio_client.dart';
import '../storage/token_storage.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final preferences = await SharedPreferences.getInstance();
  const secureStorage = FlutterSecureStorage();
  final tokens = TokenStorage(secureStorage);
  final dio = createDio(tokens);

  getIt
    ..registerSingleton<SharedPreferences>(preferences)
    ..registerSingleton<TokenStorage>(tokens)
    ..registerSingleton<Dio>(dio)
    ..registerSingleton<AuthRepository>(
      AppConfig.useMock
          ? MockAuthRepository(tokens, preferences)
          : ApiAuthRepository(dio, tokens, preferences),
    )
    ..registerSingleton<MenuRepository>(
      AppConfig.useMock
          ? MockMenuRepository(preferences)
          : ApiMenuRepository(dio, preferences),
    )
    ..registerSingleton<OrdersRepository>(
      AppConfig.useMock ? MockOrdersRepository() : ApiOrdersRepository(dio),
    )
    ..registerSingleton<DishRepository>(ApiDishRepository(dio))
    ..registerSingleton<OrderRepository>(ApiStaffOrderRepository(dio))
    ..registerSingleton<PlanningRepository>(ApiPlanningRepository(dio))
    ..registerSingleton<UsersRepository>(UsersRepository(dio))
    ..registerFactory(() => AuthCubit(getIt()))
    ..registerFactory(() => MenuCubit(getIt()))
    ..registerFactory(() => OrdersBloc(getIt()))
    ..registerFactory(() => DishesCubit(getIt()))
    ..registerFactory(() => OrdersCubit(getIt()))
    ..registerFactory(() => PlanningCubit(getIt()))
    ..registerFactoryParam<UsersCubit, String, void>(
      (adminId, _) => UsersCubit(getIt(), adminId),
    )
    ..registerFactory(CartCubit.new);
}
