import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/time_slot.dart';
import '../../../staff/presentation/bloc/planning_cubit.dart';
import '../../../staff/presentation/pages/date_field.dart';

class TimeSlotsPage extends StatelessWidget {
  const TimeSlotsPage({super.key});

  Future<void> _edit(BuildContext context, [TimeSlot? slot]) async {
    final cubit = context.read<PlanningCubit>();
    final result = await showDialog<TimeSlot>(
      context: context,
      builder: (_) => _SlotDialog(slot: slot),
    );
    if (result != null) await cubit.saveSlot(result);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<PlanningCubit>();
    final state = cubit.state;
    return Scaffold(
      appBar: AppBar(title: const Text('Créneaux')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          if (state.error != null) ListTile(title: Text(state.error!)),
          for (final slot in state.slots)
            ListTile(
              title: Text('${slot.date} · ${slot.startTime} - ${slot.endTime}'),
              subtitle: Text(
                'Places restantes : ${slot.remaining}/${slot.capacity} · '
                '${slot.isActive ? 'Actif' : 'Désactivé'}',
              ),
              onTap: () => _edit(context, slot),
              trailing: Switch(
                value: slot.isActive,
                onChanged: (v) => cubit.saveSlot(slot.copyWith(isActive: v)),
              ),
            ),
        ],
      ),
    );
  }
}

class _SlotDialog extends StatefulWidget {
  const _SlotDialog({this.slot});
  final TimeSlot? slot;
  @override
  State<_SlotDialog> createState() => _SlotDialogState();
}

class _SlotDialogState extends State<_SlotDialog> {
  final _form = GlobalKey<FormState>();
  late String _date = widget.slot?.date ?? formatDate(DateTime.now());
  late final _start = TextEditingController(text: widget.slot?.startTime);
  late final _end = TextEditingController(text: widget.slot?.endTime);
  late final _capacity = TextEditingController(
    text: widget.slot?.capacity.toString(),
  );

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _capacity.dispose();
    super.dispose();
  }

  String? _time(String? v) =>
      RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(v ?? '')
      ? null
      : 'Format HH:MM';

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      TimeSlot(
        id: widget.slot?.id ?? '',
        date: _date,
        startTime: _start.text,
        endTime: _end.text,
        capacity: int.parse(_capacity.text),
        booked: widget.slot?.booked ?? 0,
        isActive: widget.slot?.isActive ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.slot == null ? 'Nouveau créneau' : 'Modifier'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DateField(date: _date, onChanged: (d) => setState(() => _date = d)),
            TextFormField(
              controller: _start,
              validator: _time,
              decoration: const InputDecoration(labelText: 'Début (12:00)'),
            ),
            TextFormField(
              controller: _end,
              validator: (v) {
                final format = _time(v);
                if (format != null) return format;
                return v!.compareTo(_start.text) > 0
                    ? null
                    : 'La fin doit être après le début';
              },
              decoration: const InputDecoration(labelText: 'Fin (12:30)'),
            ),
            TextFormField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse(v ?? '');
                final min = widget.slot?.booked ?? 0;
                if (n == null || n <= 0) return 'Capacité invalide';
                return n < min ? 'Déjà $min réservations' : null;
              },
              decoration: const InputDecoration(labelText: 'Capacité maximale'),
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
