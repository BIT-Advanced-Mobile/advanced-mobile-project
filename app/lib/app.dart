import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'router.dart';
import 'features/admin/presentation/settings_page.dart';
import 'features/admin/presentation/users_cubit.dart';
import 'features/auth/presentation/auth_cubit.dart';
import 'features/catalog/data/fake_dish_repository.dart';
import 'features/staff/data/fake_order_repository.dart';
import 'features/staff/data/fake_planning_repository.dart';
import 'features/catalog/presentation/bloc/dishes_cubit.dart';
import 'features/staff/presentation/bloc/orders_cubit.dart';
import 'features/staff/presentation/bloc/planning_cubit.dart';

class CampusEatsApp extends StatefulWidget {
  const CampusEatsApp({super.key});
  @override
  State<CampusEatsApp> createState() => _CampusEatsAppState();
}

class _CampusEatsAppState extends State<CampusEatsApp> {
  final _auth = AuthCubit();
  final _orders = OrdersCubit(FakeOrderRepository())..load();
  final _dishes = DishesCubit(FakeDishRepository())..load();
  final _planning = PlanningCubit(FakePlanningRepository())..load();
  final _users = UsersCubit();
  final _settings = SettingsCubit();
  late final _router = buildRouter(_auth);

  @override
  void dispose() {
    _router.dispose();
    _auth.close();
    _orders.close();
    _dishes.close();
    _planning.close();
    _users.close();
    _settings.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _auth),
      BlocProvider.value(value: _orders),
      BlocProvider.value(value: _dishes),
      BlocProvider.value(value: _planning),
      BlocProvider.value(value: _users),
      BlocProvider.value(value: _settings),
    ],
    child: MaterialApp.router(
      title: 'CampusEats',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B55)),
      ),
      routerConfig: _router,
    ),
  );
}
