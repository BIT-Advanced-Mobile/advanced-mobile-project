import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/injection/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_cubit.dart';
import 'features/cart/presentation/cart_cubit.dart';
import 'features/menu/presentation/menu_cubit.dart';
import 'features/orders/presentation/orders_bloc.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  final auth = getIt<AuthCubit>()..restore();
  await auth.stream.firstWhere((state) => state.status != AuthStatus.loading);
  runApp(CampusEatsApp(auth: auth));
}

class CampusEatsApp extends StatelessWidget {
  CampusEatsApp({required this.auth, super.key});

  final AuthCubit auth;
  late final router = createRouter(auth);

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: auth),
      BlocProvider(create: (_) => getIt<CartCubit>()),
      BlocProvider(create: (_) => getIt<MenuCubit>()..load()),
      BlocProvider(create: (_) => getIt<OrdersBloc>()..add(const LoadOrders())),
    ],
    child: MaterialApp.router(
      title: 'CampusEats',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
}
