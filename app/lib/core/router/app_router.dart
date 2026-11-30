import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_cubit.dart';
import '../../features/auth/presentation/auth_page.dart';
import '../../features/admin/presentation/users_page.dart';
import '../../features/catalog/presentation/pages/dishes_page.dart';
import '../../features/catalog/presentation/pages/menus_page.dart';
import '../../features/presentation/student_shell.dart';
import '../../features/staff/presentation/pages/dashboard_page.dart' as staff;
import '../../features/staff/presentation/pages/order_detail_page.dart'
    as staff;
import '../../features/staff/presentation/pages/orders_page.dart' as staff;
import '../../features/time_slots/presentation/pages/time_slots_page.dart';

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
      final path = state.uri.path;
      final isAuthPage = [
        '/welcome',
        '/login',
        '/register',
      ].contains(state.uri.path);
      if (auth.state.status != AuthStatus.signedIn && !isAuthPage) {
        return '/welcome';
      }
      if (auth.state.status != AuthStatus.signedIn) return null;

      final role = auth.state.user?.role ?? 'student';
      final isManagementPage =
          path.startsWith('/staff') || path.startsWith('/admin');
      if (role == 'student' && isManagementPage) return '/home';
      if (role != 'student' && !isManagementPage) return '/staff';
      if (role != 'admin' && path.startsWith('/admin')) return '/staff';
      if (isAuthPage) {
        return role == 'student' ? '/home' : '/staff';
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
      GoRoute(
        path: '/staff',
        builder: (context, state) => const staff.DashboardPage(),
      ),
      GoRoute(
        path: '/staff/orders',
        builder: (context, state) => const staff.OrdersPage(),
      ),
      GoRoute(
        path: '/staff/orders/:id',
        builder: (context, state) =>
            staff.OrderDetailPage(orderId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/staff/dishes',
        builder: (context, state) => const DishesPage(),
      ),
      GoRoute(
        path: '/staff/menus',
        builder: (context, state) => const MenusPage(),
      ),
      GoRoute(
        path: '/staff/slots',
        builder: (context, state) => const TimeSlotsPage(),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (context, state) => const UsersPage(),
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
