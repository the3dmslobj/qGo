import 'package:material_ui/material_ui.dart';

import '../theme/status_colors.dart';
import '../theme/tokens.dart';

/// A small coloured dot followed by its label ("● Quiet"). The dot is
/// decoration; the label carries the meaning.
class StatusDot extends StatelessWidget {
  const StatusDot({
    super.key,
    required this.label,
    required this.tone,
    this.style,
    this.color,
  });

  final String label;
  final StatusTone tone;

  /// Defaults to labelMedium in [color] or the surface text colour.
  final TextStyle? style;

  /// Label colour (e.g. white on a cobalt top). The dot keeps its tone.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle =
        style ??
        theme.textTheme.labelMedium?.copyWith(
          color: color ?? theme.colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: context.tone(tone).base,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: Gap.sm - 2),
        Flexible(child: Text(label, style: textStyle)),
      ],
    );
  }
}
