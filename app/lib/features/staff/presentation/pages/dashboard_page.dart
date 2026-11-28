import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/auth_cubit.dart';
import '../../domain/order.dart';
import '../bloc/orders_cubit.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OrdersCubit>().state;
    final isAdmin = context.watch<AuthCubit>().state.role == Role.admin;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? 'Administration' : 'Tableau de bord'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<OrdersCubit>().load(),
          ),
          IconButton(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthCubit>().logout(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (state.loading) const LinearProgressIndicator(),
          if (state.error != null) Text(state.error!),
          for (final s in OrderStatus.values)
            Card(
              child: ListTile(
                title: Text(s.label),
                trailing: Text(
                  '${state.count(s)}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.receipt_long),
            label: const Text('Voir les commandes'),
            onPressed: () => context.push('/orders'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.restaurant_menu),
            label: const Text('Gérer les plats'),
            onPressed: () => context.push('/dishes'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.menu_book),
            label: const Text('Gérer les menus'),
            onPressed: () => context.push('/menus'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.schedule),
            label: const Text('Gérer les créneaux'),
            onPressed: () => context.push('/slots'),
          ),
          if (isAdmin) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.people),
              label: const Text('Gérer les utilisateurs'),
              onPressed: () => context.push('/admin/users'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.settings),
              label: const Text('Paramètres administrateur'),
              onPressed: () => context.push('/admin/settings'),
            ),
          ],
        ],
      ),
    );
  }
}
