import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';

/// − 2 + control with 48dp buttons. At 1, the minus becomes a bin.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.itemName,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final String itemName;
  final VoidCallback onDecrement;

  /// `null` disables "+" (sold out, or at the maximum).
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    final removes = quantity <= 1;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onDecrement,
          tooltip: removes ? 'Remove $itemName' : 'One less $itemName',
          icon: Icon(
            removes ? PhosphorIconsRegular.trash : PhosphorIconsRegular.minus,
          ),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
            semanticsLabel: '$quantity in cart',
          ),
        ),
        IconButton.filledTonal(
          onPressed: onIncrement,
          tooltip: 'One more $itemName',
          icon: const Icon(PhosphorIconsRegular.plus),
        ),
      ],
    );
  }
}
