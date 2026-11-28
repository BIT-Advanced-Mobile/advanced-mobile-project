import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Délai d'annulation en minutes avant le créneau (valeur fictive).
/// La règle devra être enregistrée et contrôlée par le backend.
class SettingsCubit extends Cubit<int> {
  SettingsCubit() : super(60);
  void setDeadline(int minutes) => emit(minutes);
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final minutes = context.watch<SettingsCubit>().state;
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Annulation autorisée jusqu\'à ce délai avant le créneau :',
          ),
          DropdownButton<int>(
            isExpanded: true,
            value: minutes,
            items: [
              for (final m in const [15, 30, 60, 120])
                DropdownMenuItem(value: m, child: Text('$m minutes')),
            ],
            onChanged: (m) {
              if (m != null) context.read<SettingsCubit>().setDeadline(m);
            },
          ),
        ],
      ),
    );
  }
}
