import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/clock_time.dart';
import '../../domain/slot.dart';

/// Chips for each 10-minute pickup slot: "12:40 · 3 left", or "Full"
/// (disabled). Slots sooner than the stall's prep time are already filtered
/// out by `pickableSlots`.
class SlotPicker extends StatelessWidget {
  const SlotPicker({
    super.key,
    required this.slots,
    required this.selected,
    required this.onSelected,
  });

  final List<Slot> slots;
  final Slot? selected;
  final ValueChanged<Slot> onSelected;

  @override
  Widget build(BuildContext context) {
    if (slots.isEmpty) {
      return Text(
        'No pickup times left today.',
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      );
    }
    return Wrap(
      spacing: Gap.sm,
      runSpacing: Gap.xs,
      children: [
        for (final slot in slots)
          ChoiceChip(
            key: ValueKey('slot-${slot.id}'),
            label: Text(
              slot.isFull
                  ? '${formatClock(slot.slotTime)} · Full'
                  : '${formatClock(slot.slotTime)} · ${slot.left} left',
            ),
            selected: slot.id == selected?.id,
            onSelected: slot.isFull ? null : (_) => onSelected(slot),
          ),
      ],
    );
  }
}
