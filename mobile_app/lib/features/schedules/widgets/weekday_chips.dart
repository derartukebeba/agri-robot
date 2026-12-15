import 'package:flutter/material.dart';
import '../models/schedule_model.dart';

/// Multi-select weekday chips (0 = Mon .. 6 = Sun).
class WeekdayChips extends StatelessWidget {
  const WeekdayChips({
    super.key,
    required this.selectedWeekdays,
    required this.onChanged,
  });

  final List<int> selectedWeekdays;
  final ValueChanged<List<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final selectedSet = selectedWeekdays.toSet();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < ScheduleModel.shortWeekdayNames.length; i++)
          FilterChip(
            label: Text(ScheduleModel.shortWeekdayNames[i]),
            selected: selectedSet.contains(i),
            selectedColor: cs.secondary,
            checkmarkColor: cs.primary,
            onSelected: (checked) {
              final next = Set<int>.from(selectedSet);
              if (checked) {
                next.add(i);
              } else {
                next.remove(i);
              }
              final sorted = next.toList()..sort();
              onChanged(sorted);
            },
          ),
      ],
    );
  }
}
