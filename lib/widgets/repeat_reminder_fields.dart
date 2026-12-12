import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// "Remind me again": how far and how long until a service is next due.
/// The caller owns the values and turns them into a due reading and date.
class RepeatReminderFields extends StatelessWidget {
  static const List<int> distancePresets = [5000, 10000];
  static const List<int> monthPresets = [6, 12];

  /// Holds the distance in km; empty means no distance reminder.
  final TextEditingController distanceController;
  final bool otherDistance;
  final int? months;

  /// A hand-picked due date, used when [months] is null.
  final DateTime? pickedDate;
  final InputDecoration distanceDecoration;

  /// Null distance means none.
  final ValueChanged<int?> onDistancePreset;
  final VoidCallback onOtherDistance;
  final VoidCallback onDistanceTyped;
  final ValueChanged<int?> onMonths;
  final VoidCallback onPickDate;

  /// What the choices come to, or null when nothing is set.
  final String? summary;

  const RepeatReminderFields({
    super.key,
    required this.distanceController,
    required this.otherDistance,
    required this.months,
    required this.pickedDate,
    required this.distanceDecoration,
    required this.onDistancePreset,
    required this.onOtherDistance,
    required this.onDistanceTyped,
    required this.onMonths,
    required this.onPickDate,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distance = int.tryParse(distanceController.text);
    final number = NumberFormat.decimalPattern('en_US');

    ChoiceChip chip(String label, bool selected, VoidCallback onTap) =>
        ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final km in distancePresets)
              chip(
                '${number.format(km)} km',
                !otherDistance && distance == km,
                () => onDistancePreset(km),
              ),
            chip('Other distance', otherDistance, onOtherDistance),
            chip(
              'No distance',
              !otherDistance && distance == null,
              () => onDistancePreset(null),
            ),
          ],
        ),
        if (otherDistance) ...[
          const SizedBox(height: 8),
          TextFormField(
            key: const Key('log-repeat-km'),
            controller: distanceController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: distanceDecoration,
            onChanged: (_) => onDistanceTyped(),
            validator: (value) => value != null && int.tryParse(value) == 0
                ? 'Enter a distance above zero'
                : null,
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in {
              ...monthPresets,
              if (months != null) months!,
            })
              chip(
                preset == 12 ? '1 year' : '$preset months',
                months == preset,
                () => onMonths(preset),
              ),
            chip('Pick date', months == null && pickedDate != null, onPickDate),
            chip(
              'No date',
              months == null && pickedDate == null,
              () => onMonths(null),
            ),
          ],
        ),
        if (summary != null) ...[
          const SizedBox(height: 12),
          Text(
            summary!,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}
