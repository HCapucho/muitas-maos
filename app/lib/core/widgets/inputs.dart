import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../format/format.dart';

/// − value + control for quantities (doses, boxes, days).
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.step = 1,
    this.min = 0,
    this.max = 999,
    this.label,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double step;
  final double min;
  final double max;

  /// Text after the number, e.g. "comprimido".
  final String Function(double value)? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = this.label;
    Widget button(IconData icon, String tooltip, double? next) => IconButton(
      tooltip: tooltip,
      onPressed: next == null ? null : () => onChanged(next),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.teal,
        disabledBackgroundColor: AppColors.white.withValues(alpha: 0.5),
        side: const BorderSide(color: AppColors.line),
      ),
      icon: Icon(icon, size: 20),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(
          Icons.remove_rounded,
          'Diminuir',
          value - step >= min - 0.0001 ? value - step : null,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(Format.quantity(value), style: theme.textTheme.titleLarge),
                if (label != null)
                  Text(
                    label(value),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.inkSoft,
                    ),
                  ),
              ],
            ),
          ),
        ),
        button(
          Icons.add_rounded,
          'Aumentar',
          value + step <= max + 0.0001 ? value + step : null,
        ),
      ],
    );
  }
}

/// The seven days of the week as round toggles (0 = Sunday).
class WeekdayPicker extends StatelessWidget {
  const WeekdayPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var day = 0; day < 7; day++)
          _DayToggle(
            letter: Format.weekdaysLetter[day],
            name: Format.weekdaysLong[day],
            selected: selected.contains(day),
            onTap: () {
              final next = {...selected};
              if (!next.remove(day)) next.add(day);
              // At least one day: a dose with no day doesn't exist.
              if (next.isNotEmpty) onChanged(next);
            },
          ),
      ],
    );
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({
    required this.letter,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: name,
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.teal : AppColors.white,
        shape: CircleBorder(
          side: BorderSide(color: selected ? AppColors.teal : AppColors.line),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 38,
            child: Center(
              child: Text(
                letter,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.white : AppColors.inkSoft,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Field that opens a picker (date, time) and shows the chosen value.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: value != null && onClear != null
              ? IconButton(
                  tooltip: 'Limpar',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onClear,
                )
              : null,
        ),
        isEmpty: value == null,
        child: value == null ? null : Text(value),
      ),
    );
  }
}

/// Pick one option among a few, as pills.
class ChoicePills<T> extends StatelessWidget {
  const ChoicePills({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (value, label) in options)
          ChoiceChip(
            label: Text(label),
            selected: value == selected,
            showCheckmark: false,
            selectedColor: AppColors.teal,
            backgroundColor: AppColors.white,
            side: BorderSide(
              color: value == selected ? AppColors.teal : AppColors.line,
            ),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: value == selected ? AppColors.white : AppColors.ink,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            onSelected: (_) => onSelected(value),
          ),
      ],
    );
  }
}
