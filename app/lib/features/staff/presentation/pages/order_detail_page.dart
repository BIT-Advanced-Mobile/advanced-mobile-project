import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/orders_cubit.dart';

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<OrdersCubit>();
    final matches = cubit.state.orders.where((o) => o.id == orderId);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Commande introuvable')),
      );
    }
    final order = matches.first;
    final next = order.status.next;
    return Scaffold(
      appBar: AppBar(title: Text(order.id)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            order.studentName,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text('Créneau : ${order.timeSlot}'),
          Text('Statut : ${order.status.label}'),
          const Divider(),
          for (final item in order.items)
            ListTile(
              title: Text(item.dishName),
              subtitle: Text('Quantité : ${item.quantity}'),
              trailing: Text('${item.quantity * item.unitPrice}'),
            ),
          const Divider(),
          Text(
            'Total : ${order.totalAmount}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (cubit.state.error != null) Text(cubit.state.error!),
          const SizedBox(height: 24),
          if (next != null)
            FilledButton(
              onPressed: () => cubit.advance(order),
              child: Text('Passer à « ${next.label} »'),
            ),
        ],
      ),
    );
  }
}
