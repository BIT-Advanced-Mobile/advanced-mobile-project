import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_cubit.dart';
import '../../features/auth/presentation/auth_page.dart';
import '../../features/presentation/student_shell.dart';

class AppRouterRefresh extends ChangeNotifier {
  AppRouterRefresh(AuthCubit auth) {
    _subscription = auth.stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

GoRouter createRouter(AuthCubit auth) {
  final refresh = AppRouterRefresh(auth);
  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final isAuthPage = [
        '/welcome',
        '/login',
        '/register',
      ].contains(state.uri.path);
      if (auth.state.status != AuthStatus.signedIn && !isAuthPage) {
        return '/welcome';
      }
      if (auth.state.status == AuthStatus.signedIn && isAuthPage) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const AuthPage(mode: AuthPageMode.welcome),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const AuthPage(mode: AuthPageMode.login),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) =>
            const AuthPage(mode: AuthPageMode.register),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            StudentShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/home', builder: (context, state) => const HomePage()),
          GoRoute(path: '/menu', builder: (context, state) => const MenuPage()),
          GoRoute(path: '/cart', builder: (context, state) => const CartPage()),
          GoRoute(
            path: '/orders',
            builder: (context, state) => const OrdersPage(),
          ),
          GoRoute(
            path: '/checkout',
            builder: (context, state) => const CheckoutPage(),
          ),
          GoRoute(
            path: '/dish/:id',
            builder: (context, state) =>
                DishPage(dishId: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
}
