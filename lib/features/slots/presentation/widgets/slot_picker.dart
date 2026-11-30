import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/clock_time.dart';
import '../../domain/slot.dart';

/// Chips for each 10-minute pickup slot: the time in bold with "3 left" (or
/// "Full", dimmed and disabled) below it. The chosen chip is cobalt. Slots
/// sooner than the stall's prep time are already filtered out by
/// `pickableSlots`.
///
/// Each chip is two short lines, so it stays narrow and never clips with
/// large text; the row wraps onto more lines instead.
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

  static String _left(Slot slot) => slot.isFull ? 'Full' : '${slot.left} left';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    if (slots.isEmpty) {
      return Text(
        'No pickup times left today.',
        style: theme.textTheme.bodyMedium?.copyWith(color: qgo.mute),
      );
    }
    return Wrap(
      spacing: Gap.sm,
      runSpacing: Gap.sm,
      children: [
        for (final slot in slots)
          _chip(context, slot, selected: slot.id == selected?.id),
      ],
    );
  }

  Widget _chip(BuildContext context, Slot slot, {required bool selected}) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    final scheme = theme.colorScheme;
    final time = formatClock(slot.slotTime);
    final fg = selected ? qgo.onCobalt : scheme.onSurface;
    final sub = selected ? qgo.onCobalt.withValues(alpha: 0.85) : qgo.mute;

    final chip = ChoiceChip(
      key: ValueKey('slot-${slot.id}'),
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      padding: const EdgeInsets.symmetric(horizontal: Gap.xs, vertical: 6),
      labelPadding: const EdgeInsets.symmetric(horizontal: Gap.sm),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.md)),
      ),
      side: BorderSide(color: selected ? qgo.cobalt : qgo.line),
      backgroundColor: scheme.surface,
      disabledColor: scheme.surface,
      selectedColor: qgo.cobalt,
      label: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: time,
              style: theme.textTheme.titleSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
            const TextSpan(text: '\n'),
            TextSpan(
              text: _left(slot),
              style: theme.textTheme.labelSmall?.copyWith(
                color: sub,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        // Chips limit labels to one line unless told otherwise.
        maxLines: 2,
        semanticsLabel: slot.isFull
            ? '$time, full'
            : '$time, ${slot.left} ${slot.left == 1 ? 'place' : 'places'} left',
      ),
      selected: selected,
      onSelected: slot.isFull ? null : (_) => onSelected(slot),
    );
    // Full slots are dimmed; they're disabled, so screen readers say so too.
    return slot.isFull ? Opacity(opacity: 0.75, child: chip) : chip;
  }
}
