import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_format.dart';
import '../auth/presentation/auth_cubit.dart';
import '../auth/presentation/auth_page.dart';
import '../cart/presentation/cart_cubit.dart';
import '../menu/domain/dish.dart';
import '../menu/presentation/menu_cubit.dart';
import '../menu/presentation/dish_photo.dart';
import '../orders/domain/order.dart';
import '../orders/presentation/orders_bloc.dart';

class StudentShell extends StatelessWidget {
  const StudentShell({required this.location, required this.child, super.key});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final title = switch (location) {
      '/home' => 'Accueil',
      '/menu' => 'Le menu',
      '/cart' => 'Mon panier',
      '/orders' => 'Mes commandes',
      '/checkout' => 'Confirmation',
      _ => 'CampusEats',
    };
    final selected = switch (location) {
      '/menu' => 1,
      '/cart' || '/checkout' => 2,
      '/orders' => 3,
      _ => 0,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: () async {
              await context.read<AuthCubit>().signOut();
              if (context.mounted) context.go('/welcome');
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (index) {
          const routes = ['/home', '/menu', '/cart', '/orders'];
          context.go(routes[index]);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            label: 'Panier',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Commandes',
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user;
    final today = DateTime.now();
    const weekdays = [
      'lundi',
      'mardi',
      'mercredi',
      'jeudi',
      'vendredi',
      'samedi',
      'dimanche',
    ];
    const months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Text(
          'Bonjour ${user?.name.split(' ').first ?? 'Étudiant'} 👋',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppTheme.green,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          '${weekdays[today.weekday - 1].capitalize()}, ${today.day} ${months[today.month - 1]}',
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(21),
          decoration: BoxDecoration(
            color: AppTheme.green,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Votre pause déjeuner,\nen toute simplicité.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Commandez maintenant, récupérez plus tard.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/images/poulet_braise.jpg',
                  height: 82,
                  width: 82,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 82,
                    width: 82,
                    color: Colors.white24,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.restaurant,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Au menu aujourd’hui',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: () => context.go('/menu'),
              child: const Text('Tout voir'),
            ),
          ],
        ),
        BlocBuilder<MenuCubit, MenuState>(
          builder: (context, state) {
            if (state.status == MenuStatus.loading && state.dishes.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(36),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (state.status == MenuStatus.failure) {
              return _MessageState(
                message: state.error ?? 'Menu indisponible.',
                onRetry: () => context.read<MenuCubit>().load(),
              );
            }
            if (state.dishes.isEmpty) {
              return const _EmptyState(
                icon: Icons.restaurant_menu,
                message: 'Aucun plat au menu pour le moment.',
              );
            }
            return Column(
              children: state.dishes.take(3).map((dish) {
                return DishCard(
                  dish: dish,
                  onTap: () => context.go('/dish/${dish.id}'),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 8),
        BlocBuilder<OrdersBloc, OrdersState>(
          builder: (context, state) {
            final active = state.orders
                .where(
                  (order) =>
                      order.status != OrderStatus.cancelled &&
                      order.status != OrderStatus.collected,
                )
                .length;
            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.lightGreen,
                  child: Icon(Icons.receipt_long, color: AppTheme.green),
                ),
                title: const Text('Mes commandes'),
                subtitle: Text(
                  '$active commande${active == 1 ? '' : 's'} en cours',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/orders'),
              ),
            );
          },
        ),
      ],
    );
  }
}

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<MenuCubit, MenuState>(
    builder: (context, state) {
      if (state.status == MenuStatus.loading && state.dishes.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state.status == MenuStatus.failure && state.dishes.isEmpty) {
        return _MessageState(
          message: state.error ?? 'Menu indisponible.',
          onRetry: () => context.read<MenuCubit>().load(),
        );
      }
      if (state.dishes.isEmpty) {
        return const _EmptyState(
          icon: Icons.restaurant_menu,
          message: 'Aucun plat au menu pour le moment.',
        );
      }
      return RefreshIndicator(
        onRefresh: () => context.read<MenuCubit>().load(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          children: [
            const Text(
              'Des plats frais préparés chaque jour dans votre cantine.',
              style: TextStyle(color: Colors.black54),
            ),
            if (state.error != null) ...[
              const SizedBox(height: 10),
              Text(
                state.error!,
                style: const TextStyle(color: Colors.deepOrange),
              ),
            ],
            const SizedBox(height: 14),
            ...state.dishes.map(
              (dish) => DishCard(
                dish: dish,
                onTap: () => context.go('/dish/${dish.id}'),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class DishCard extends StatelessWidget {
  const DishCard({required this.dish, required this.onTap, super.key});
  final Dish dish;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DishPhoto(
              dish: dish,
              height: 174,
              width: double.infinity,
              borderRadius: 16,
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: Text(
                    dish.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.lightGreen,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    dish.category,
                    style: const TextStyle(
                      color: AppTheme.green,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              dish.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatFcfa(dish.price),
                    style: const TextStyle(
                      color: AppTheme.green,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: dish.available
                      ? () {
                          context.read<CartCubit>().add(dish);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('${dish.name} ajouté au panier'),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                        }
                      : null,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Ajouter'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class DishPage extends StatelessWidget {
  const DishPage({required this.dishId, super.key});
  final String dishId;

  @override
  Widget build(BuildContext context) {
    final dish = context
        .watch<MenuCubit>()
        .state
        .dishes
        .where((item) => item.id == dishId)
        .firstOrNull;
    if (dish == null) {
      return const _EmptyState(
        icon: Icons.search_off,
        message: 'Ce plat n’est plus disponible.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        DishPhoto(
          dish: dish,
          height: 260,
          width: double.infinity,
          borderRadius: 24,
        ),
        const SizedBox(height: 22),
        Text(
          dish.category.toUpperCase(),
          style: const TextStyle(color: AppTheme.green, letterSpacing: 1.2),
        ),
        const SizedBox(height: 8),
        Text(
          dish.name,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Text(
          dish.description,
          style: const TextStyle(color: Colors.black54, height: 1.5),
        ),
        const SizedBox(height: 18),
        Text(
          formatFcfa(dish.price),
          style: const TextStyle(
            color: AppTheme.green,
            fontWeight: FontWeight.w800,
            fontSize: 23,
          ),
        ),
        const SizedBox(height: 22),
        ElevatedButton.icon(
          onPressed: dish.available
              ? () {
                  context.read<CartCubit>().add(dish);
                  context.go('/cart');
                }
              : null,
          icon: const Icon(Icons.add_shopping_cart),
          label: const Text('Ajouter au panier'),
        ),
      ],
    );
  }
}

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<CartCubit, CartState>(
    builder: (context, state) {
      if (state.lines.isEmpty) {
        return const _EmptyState(
          icon: Icons.shopping_bag_outlined,
          message: 'Votre panier est vide.\nLe menu du jour vous attend !',
          actionLabel: 'Découvrir le menu',
          actionRoute: '/menu',
        );
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          ...state.lines.map(
            (line) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    DishPhoto(
                      dish: line.dish,
                      height: 62,
                      width: 62,
                      borderRadius: 12,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line.dish.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatFcfa(line.dish.price * line.quantity),
                            style: const TextStyle(color: AppTheme.green),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          context.read<CartCubit>().decrement(line.dish.id),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${line.quantity}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      onPressed: () =>
                          context.read<CartCubit>().increment(line.dish.id),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(17),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    formatFcfa(state.total),
                    style: const TextStyle(
                      color: AppTheme.green,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () => context.go('/checkout'),
            child: const Text('Choisir un créneau'),
          ),
        ],
      );
    },
  );
}

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  TimeSlot? _selected;

  @override
  Widget build(BuildContext context) => BlocConsumer<OrdersBloc, OrdersState>(
    listenWhen: (previous, current) =>
        current.message != null || current.error != null,
    listener: (context, state) {
      final message = state.message ?? state.error;
      if (message != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        if (state.message != null) context.go('/orders');
      }
    },
    builder: (context, orderState) {
      final cart = context.watch<CartCubit>().state;
      if (cart.lines.isEmpty) {
        return const _EmptyState(
          icon: Icons.shopping_bag_outlined,
          message: 'Ajoutez des plats avant de confirmer votre commande.',
          actionLabel: 'Voir le menu',
          actionRoute: '/menu',
        );
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          const Text(
            'Récapitulatif',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                ...cart.lines.map(
                  (line) => ListTile(
                    title: Text(line.dish.name),
                    subtitle: Text('Quantité : ${line.quantity}'),
                    trailing: Text(formatFcfa(line.dish.price * line.quantity)),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text(
                    'Total',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  trailing: Text(
                    formatFcfa(cart.total),
                    style: const TextStyle(
                      color: AppTheme.green,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Choisissez votre retrait',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
          ),
          const SizedBox(height: 10),
          if (orderState.loading && orderState.slots.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else if (orderState.slots.isEmpty)
            _MessageState(
              message: orderState.error ?? 'Aucun créneau disponible.',
              onRetry: () => context.read<OrdersBloc>().add(const LoadOrders()),
            )
          else
            RadioGroup<TimeSlot>(
              groupValue: _selected,
              onChanged: (value) => setState(() => _selected = value),
              child: Column(
                children: orderState.slots.map((slot) {
                  final full = slot.availablePlaces <= 0;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 9),
                    child: Opacity(
                      opacity: full ? .55 : 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Radio<TimeSlot>(value: slot),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${slot.start} – ${slot.end}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    full
                                        ? 'Complet'
                                        : '${slot.availablePlaces} places disponibles',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          if (orderState.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ErrorBanner(message: orderState.error!),
            ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _selected == null || orderState.submitting
                ? null
                : () => context.read<OrdersBloc>().add(
                    PlaceOrder(context.read<CartCubit>(), _selected!),
                  ),
            child: orderState.submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Confirmer ma commande'),
          ),
          const SizedBox(height: 8),
          const Text(
            'En mode démonstration, la commande est simulée et non envoyée au serveur.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black45, fontSize: 12),
          ),
        ],
      );
    },
  );
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  bool _history = false;

  @override
  Widget build(BuildContext context) => BlocConsumer<OrdersBloc, OrdersState>(
    listenWhen: (previous, current) =>
        current.message != null || current.error != null,
    listener: (context, state) {
      final message = state.message ?? state.error;
      if (message != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    },
    builder: (context, state) {
      final shown = state.orders.where((order) {
        final archived =
            order.status == OrderStatus.cancelled ||
            order.status == OrderStatus.collected;
        return _history ? archived : !archived;
      }).toList();
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('En cours')),
                ButtonSegment(value: true, label: Text('Historique')),
              ],
              selected: {_history},
              onSelectionChanged: (value) =>
                  setState(() => _history = value.first),
            ),
          ),
          Expanded(
            child: state.loading && state.orders.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.error != null && state.orders.isEmpty
                ? _MessageState(
                    message: state.error!,
                    onRetry: () =>
                        context.read<OrdersBloc>().add(const LoadOrders()),
                  )
                : shown.isEmpty
                ? _EmptyState(
                    icon: _history
                        ? Icons.history
                        : Icons.receipt_long_outlined,
                    message: _history
                        ? 'Votre historique est encore vide.'
                        : 'Aucune commande en cours.',
                    actionLabel: 'Commander un repas',
                    actionRoute: '/menu',
                  )
                : RefreshIndicator(
                    onRefresh: () async =>
                        context.read<OrdersBloc>().add(const LoadOrders()),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: shown.length,
                      itemBuilder: (context, index) {
                        final order = shown[index];
                        return OrderCard(
                          order: order,
                          onCancel: order.canCancel
                              ? () => _confirmCancel(context, order)
                              : null,
                          onTap: () => _showOrder(context, order),
                        );
                      },
                    ),
                  ),
          ),
        ],
      );
    },
  );

  Future<void> _confirmCancel(BuildContext context, StudentOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler cette commande ?'),
        content: const Text('Cette action ne peut pas être annulée.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Garder ma commande'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Annuler la commande'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<OrdersBloc>().add(CancelOrder(order.id));
    }
  }

  void _showOrder(BuildContext context, StudentOrder order) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Commande ${order.id}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text('Retrait : ${order.pickupTime}'),
              const SizedBox(height: 12),
              ...order.lines.map(
                (line) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${line.quantity} × ${line.dish.name}'),
                      ),
                      Text(formatFcfa(line.dish.price * line.quantity)),
                    ],
                  ),
                ),
              ),
              const Divider(height: 22),
              Text(
                'Total : ${formatFcfa(order.total)}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              if (order.isMock)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Commande de démonstration (non transmise au serveur).',
                    style: TextStyle(color: Colors.deepOrange, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  const OrderCard({
    required this.order,
    required this.onTap,
    this.onCancel,
    super.key,
  });
  final StudentOrder order;
  final VoidCallback onTap;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Commande ${order.id}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                _StatusChip(status: order.status),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              order.lines
                  .map((line) => '${line.quantity}× ${line.dish.name}')
                  .join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.schedule, size: 16, color: Colors.black54),
                const SizedBox(width: 5),
                Text(
                  order.pickupTime,
                  style: const TextStyle(color: Colors.black54),
                ),
                const Spacer(),
                Text(
                  formatFcfa(order.total),
                  style: const TextStyle(
                    color: AppTheme.green,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (order.isMock)
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: Text(
                  'Mode démonstration · non envoyé au serveur',
                  style: TextStyle(color: Colors.deepOrange, fontSize: 11),
                ),
              ),
            if (onCancel != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Annuler'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      OrderStatus.received => const Color(0xFF426A9D),
      OrderStatus.preparing => const Color(0xFFB36B00),
      OrderStatus.ready => AppTheme.green,
      OrderStatus.collected => Colors.blueGrey,
      OrderStatus.cancelled => Colors.red,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.actionRoute,
  });
  final IconData icon;
  final String message;
  final String? actionLabel;
  final String? actionRoute;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 54, color: AppTheme.green.withValues(alpha: .65)),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54, height: 1.4),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => context.go(actionRoute!),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    ),
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 44, color: Colors.black45),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    ),
  );
}

extension _Capitalize on String {
  String capitalize() =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}
