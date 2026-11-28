import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'features/admin/presentation/settings_page.dart';
import 'features/admin/presentation/users_page.dart';
import 'features/auth/presentation/auth_cubit.dart';
import 'features/auth/presentation/login_page.dart';
import 'features/staff/presentation/pages/dashboard_page.dart';
import 'features/catalog/presentation/pages/dishes_page.dart';
import 'features/catalog/presentation/pages/menus_page.dart';
import 'features/staff/presentation/pages/order_detail_page.dart';
import 'features/staff/presentation/pages/orders_page.dart';
import 'features/time_slots/presentation/pages/time_slots_page.dart';

/// Réévalue les redirections à chaque changement d'authentification.
class _Refresh extends ChangeNotifier {
  _Refresh(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

GoRouter buildRouter(AuthCubit auth) => GoRouter(
  refreshListenable: _Refresh(auth.stream),
  redirect: (context, state) {
    final loggedIn = auth.state.role != null;
    final onLogin = state.matchedLocation == '/login';
    if (!loggedIn) return onLogin ? null : '/login';
    if (state.matchedLocation.startsWith('/admin') &&
        auth.state.role != Role.admin) {
      return '/';
    }
    return onLogin ? '/' : null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/', builder: (_, _) => const DashboardPage()),
    GoRoute(path: '/dishes', builder: (_, _) => const DishesPage()),
    GoRoute(path: '/menus', builder: (_, _) => const MenusPage()),
    GoRoute(path: '/slots', builder: (_, _) => const TimeSlotsPage()),
    GoRoute(path: '/admin/users', builder: (_, _) => const UsersPage()),
    GoRoute(path: '/admin/settings', builder: (_, _) => const SettingsPage()),
    GoRoute(path: '/orders', builder: (_, _) => const OrdersPage()),
    GoRoute(
      path: '/orders/:id',
      builder: (_, s) => OrderDetailPage(orderId: s.pathParameters['id']!),
    ),
  ],
);
