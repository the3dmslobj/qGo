import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';

/// Reasons staff pick from when cancelling. "Other" asks for a short text.
const kCancelReasons = [
  'Sold out',
  'Stall closing early',
  'Student asked',
  kOtherReason,
];

const kOtherReason = 'Other';

/// Longest free-text reason, matching the server's limit.
const kMaxCancelReasonLength = 120;

/// Asks why an order is being cancelled. Pops with the reason to send, or
/// `null` when staff keep the order.
class CancelOrderDialog extends StatefulWidget {
  const CancelOrderDialog({super.key, required this.displayNumber});

  /// "#A042".
  final String displayNumber;

  @override
  State<CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends State<CancelOrderDialog> {
  String? _choice;
  final _other = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  /// What gets sent, or null while the form is incomplete.
  String? get _reason {
    if (_choice != kOtherReason) return _choice;
    final text = _other.text.trim();
    return text.isEmpty ? null : text;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final danger = context.tone(StatusTone.danger);
    final reason = _reason;

    return AlertDialog(
      scrollable: true,
      title: Text('Cancel ${widget.displayNumber}?'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'The student will see this reason.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Gap.sm),
            RadioGroup<String>(
              groupValue: _choice,
              onChanged: (value) => setState(() => _choice = value),
              child: Column(
                children: [
                  for (final r in kCancelReasons)
                    RadioListTile<String>(
                      value: r,
                      title: Text(r),
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
            if (_choice == kOtherReason)
              TextField(
                key: const Key('cancel-reason-text'),
                controller: _other,
                autofocus: true,
                maxLength: kMaxCancelReasonLength,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Reason'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Keep order'),
        ),
        FilledButton(
          key: const Key('confirm-cancel'),
          onPressed: reason == null
              ? null
              : () => Navigator.of(context).pop(reason),
          style: FilledButton.styleFrom(
            backgroundColor: danger.container,
            foregroundColor: danger.onContainer,
          ),
          child: const Text('Cancel order'),
        ),
      ],
    );
  }
}
