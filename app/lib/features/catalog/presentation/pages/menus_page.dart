import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/dish.dart';
import '../../domain/menu.dart';
import '../bloc/dishes_cubit.dart';
import '../../../staff/presentation/bloc/planning_cubit.dart';
import '../../../staff/presentation/pages/date_field.dart';

class MenusPage extends StatelessWidget {
  const MenusPage({super.key});

  Future<void> _edit(BuildContext context, [Menu? menu]) async {
    final cubit = context.read<PlanningCubit>();
    final dishes = context.read<DishesCubit>().state.dishes;
    final result = await showDialog<Menu>(
      context: context,
      builder: (_) => _MenuDialog(menu: menu, dishes: dishes),
    );
    if (result != null) await cubit.saveMenu(result);
  }

  Future<void> _delete(BuildContext context, Menu menu) async {
    final cubit = context.read<PlanningCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Supprimer « ${menu.title} » ?'),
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
    if (ok == true) await cubit.deleteMenu(menu.id);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<PlanningCubit>();
    final state = cubit.state;
    final dishes = context.watch<DishesCubit>().state.dishes;
    return Scaffold(
      appBar: AppBar(title: const Text('Menus')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          if (state.error != null) ListTile(title: Text(state.error!)),
          if (state.menus.isEmpty) const ListTile(title: Text('Aucun menu')),
          for (final menu in state.menus)
            ListTile(
              title: Text('${menu.title} – ${menu.date}'),
              subtitle: Text(
                '${dishes.where((d) => menu.dishIds.contains(d.id)).map((d) => d.name).join(', ')}\n'
                '${menu.isPublished ? 'Publié' : 'Brouillon'}',
              ),
              isThreeLine: true,
              onTap: () => _edit(context, menu),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: menu.isPublished,
                    onChanged: (v) =>
                        cubit.saveMenu(menu.copyWith(isPublished: v)),
                  ),
                  IconButton(
                    tooltip: 'Supprimer',
                    icon: const Icon(Icons.delete),
                    onPressed: () => _delete(context, menu),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuDialog extends StatefulWidget {
  const _MenuDialog({this.menu, required this.dishes});
  final Menu? menu;
  final List<Dish> dishes;
  @override
  State<_MenuDialog> createState() => _MenuDialogState();
}

class _MenuDialogState extends State<_MenuDialog> {
  late final _title = TextEditingController(text: widget.menu?.title);
  late String _date = widget.menu?.date ?? formatDate(DateTime.now());
  late final Set<String> _selected = {...?widget.menu?.dishIds};
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    // Ignore les plats supprimés depuis la création du menu.
    final ids = [
      for (final d in widget.dishes)
        if (_selected.contains(d.id)) d.id,
    ];
    if (_title.text.trim().isEmpty || ids.isEmpty) {
      setState(() => _error = 'Ajoutez un titre et au moins un plat');
      return;
    }
    Navigator.pop(
      context,
      Menu(
        id: widget.menu?.id ?? '',
        date: _date,
        title: _title.text.trim(),
        dishIds: ids,
        isPublished: widget.menu?.isPublished ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.menu == null ? 'Nouveau menu' : 'Modifier le menu'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Titre'),
          ),
          DateField(date: _date, onChanged: (d) => setState(() => _date = d)),
          for (final dish in widget.dishes)
            CheckboxListTile(
              title: Text(dish.name),
              value: _selected.contains(dish.id),
              onChanged: (v) => setState(
                () => v == true
                    ? _selected.add(dish.id)
                    : _selected.remove(dish.id),
              ),
            ),
          if (_error != null) Text(_error!),
        ],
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
