import 'package:material_ui/material_ui.dart';

import '../theme/qgo_colors.dart';

/// Small uppercase label above a section or inside a cobalt top
/// ("PICKUP TIME", "NOODLE BAR · #A042"). Marked as a heading for screen
/// readers when [header] is true.
class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key, this.color, this.header = false});

  final String text;

  /// Defaults to the muted text colour.
  final Color? color;
  final bool header;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: color ?? context.qgo.mute,
      fontSize: 11.5,
      letterSpacing: 1.1,
      fontWeight: FontWeight.w700,
    );
    return Semantics(
      header: header,
      child: Text(text.toUpperCase(), style: style),
    );
  }
}
