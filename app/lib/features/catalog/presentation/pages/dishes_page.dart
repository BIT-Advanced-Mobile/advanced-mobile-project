import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/dish.dart';
import '../bloc/dishes_cubit.dart';

class DishesPage extends StatelessWidget {
  const DishesPage({super.key});

  Future<void> _edit(BuildContext context, [Dish? dish]) async {
    final cubit = context.read<DishesCubit>();
    final result = await showDialog<Dish>(
      context: context,
      builder: (_) => _DishDialog(dish: dish),
    );
    if (result != null) await cubit.save(result);
  }

  Future<void> _confirmDelete(BuildContext context, Dish dish) async {
    final cubit = context.read<DishesCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Supprimer « ${dish.name} » ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok == true) await cubit.delete(dish.id);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<DishesCubit>();
    final state = cubit.state;
    return Scaffold(
      appBar: AppBar(title: const Text('Plats')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          if (state.error != null) ListTile(title: Text(state.error!)),
          if (state.dishes.isEmpty) const ListTile(title: Text('Aucun plat')),
          for (final dish in state.dishes)
            ListTile(
              title: Text('${dish.name} – ${dish.price}'),
              subtitle: Text(
                '${dish.description}\n${dish.isAvailable ? 'Disponible' : 'Indisponible'}',
              ),
              isThreeLine: true,
              onTap: () => _edit(context, dish),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: dish.isAvailable,
                    onChanged: (v) => cubit.save(dish.copyWith(isAvailable: v)),
                  ),
                  IconButton(
                    tooltip: 'Supprimer',
                    icon: const Icon(Icons.delete),
                    onPressed: () => _confirmDelete(context, dish),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DishDialog extends StatefulWidget {
  const _DishDialog({this.dish});
  final Dish? dish;
  @override
  State<_DishDialog> createState() => _DishDialogState();
}

class _DishDialogState extends State<_DishDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.dish?.name);
  late final _description = TextEditingController(
    text: widget.dish?.description,
  );
  late final _price = TextEditingController(
    text: widget.dish?.price.toString(),
  );

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    super.dispose();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      Dish(
        id: widget.dish?.id ?? '',
        name: _name.text.trim(),
        description: _description.text.trim(),
        price: int.parse(_price.text.trim()),
        image: widget.dish?.image ?? '',
        isAvailable: widget.dish?.isAvailable ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.dish == null ? 'Nouveau plat' : 'Modifier le plat'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              validator: _required,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            TextFormField(
              controller: _description,
              validator: _required,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse(v?.trim() ?? '');
                return (n == null || n <= 0) ? 'Prix invalide' : null;
              },
              decoration: const InputDecoration(labelText: 'Prix'),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
    ],
  );
}
