import 'package:flutter/material.dart';

String formatDate(DateTime d) => d.toIso8601String().substring(0, 10);

class DateField extends StatelessWidget {
  const DateField({super.key, required this.date, required this.onChanged});
  final String date;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text('Date : $date'),
    trailing: const Icon(Icons.calendar_today),
    onTap: () async {
      final picked = await showDatePicker(
        context: context,
        initialDate: DateTime.parse(date),
        firstDate: DateTime(2025),
        lastDate: DateTime(2030),
      );
      if (picked != null) onChanged(formatDate(picked));
    },
  );
}
