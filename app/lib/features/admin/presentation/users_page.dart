import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/app_user.dart';
import 'users_cubit.dart';

class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<UsersCubit>();
    final state = cubit.state;
    return Scaffold(
      appBar: AppBar(title: const Text('Utilisateurs')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (state.loading) const LinearProgressIndicator(),
          if (state.error != null) ListTile(title: Text(state.error!)),
          TextFormField(
            initialValue: state.query,
            onChanged: cubit.search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              labelText: 'Nom ou email',
            ),
          ),
          if (state.visible.isEmpty)
            const ListTile(title: Text('Aucun utilisateur')),
          for (final user in state.visible)
            Card(
              key: ValueKey(user.id),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: Text(user.fullName),
                      subtitle: Text(
                        '${user.email}\n${user.isActive ? 'Compte actif' : 'Compte désactivé'}',
                      ),
                      value: user.isActive,
                      onChanged: user.id == state.currentAdminId
                          ? null
                          : (v) => cubit.setActive(user.id, v),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButton<UserRole>(
                        isExpanded: true,
                        value: user.role,
                        items: [
                          for (final role in UserRole.values)
                            DropdownMenuItem(
                              value: role,
                              child: Text(role.label),
                            ),
                        ],
                        onChanged: user.id == state.currentAdminId
                            ? null
                            : (role) {
                                if (role != null) cubit.setRole(user.id, role);
                              },
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
