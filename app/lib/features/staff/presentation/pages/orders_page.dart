import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/orders_cubit.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<OrdersCubit>();
    final state = cubit.state;
    return Scaffold(
      appBar: AppBar(title: const Text('Commandes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextFormField(
              initialValue: state.query,
              onChanged: cubit.search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Numéro ou nom de l\'étudiant',
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final slot in <String?>[null, ...state.slots])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(slot ?? 'Tous'),
                      selected: state.slot == slot,
                      onSelected: (_) => cubit.filterSlot(slot),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: state.visible.isEmpty
                ? const Center(child: Text('Aucune commande'))
                : ListView(
                    children: [
                      for (final o in state.visible)
                        ListTile(
                          title: Text('${o.id} – ${o.studentName}'),
                          subtitle: Text('${o.timeSlot} · ${o.totalAmount}'),
                          trailing: Chip(label: Text(o.status.label)),
                          onTap: () => context.push('/staff/orders/${o.id}'),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
