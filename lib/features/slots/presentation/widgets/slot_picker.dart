import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/clock_time.dart';
import '../../domain/slot.dart';

/// Chips for each 10-minute pickup slot: "12:40 · 3 left", or "Full"
/// (disabled). Slots sooner than the stall's prep time are already filtered
/// out by `pickableSlots`.
///
/// A chip's label never wraps (it fades out instead), so when a one-line
/// label wouldn't fit the row, e.g. with very large text, every chip puts
/// the places left on a second line.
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
    if (slots.isEmpty) {
      return Text(
        'No pickup times left today.',
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = !_oneLineFits(context, constraints.maxWidth);
        return Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.xs,
          children: [
            for (final slot in slots)
              ChoiceChip(
                key: ValueKey('slot-${slot.id}'),
                // The checkmark takes a label-tall square: no room for it
                // next to a two-line label. The fill still shows the choice.
                showCheckmark: !stacked,
                label: Text(
                  '${formatClock(slot.slotTime)}'
                  '${stacked ? '\n' : ' · '}${_left(slot)}',
                  textAlign: TextAlign.center,
                  // Chips limit labels to one line unless told otherwise.
                  maxLines: stacked ? 2 : null,
                  semanticsLabel: slot.isFull
                      ? '${formatClock(slot.slotTime)}, full'
                      : '${formatClock(slot.slotTime)}, '
                            '${slot.left} ${slot.left == 1 ? 'place' : 'places'} left',
                ),
                selected: slot.id == selected?.id,
                onSelected: slot.isFull ? null : (_) => onSelected(slot),
              ),
          ],
        );
      },
    );
  }

  /// Whether the longest one-line label, plus the chip's padding and
  /// checkmark, fits in [width].
  bool _oneLineFits(BuildContext context, double width) {
    final style =
        ChipTheme.of(context).labelStyle ??
        Theme.of(context).textTheme.labelLarge;
    var fits = true;
    for (final slot in slots) {
      final painter = TextPainter(
        text: TextSpan(
          text: '${formatClock(slot.slotTime)} · ${_left(slot)}',
          style: style,
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      // Padding and label padding (8 each side), the border, and a
      // label-tall checkmark.
      fits = painter.width + 2 * 8 + 2 * 8 + 2 + painter.height <= width;
      painter.dispose();
      if (!fits) break;
    }
    return fits;
  }
}
