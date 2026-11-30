import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'reconnecting_banner.dart';

extension LiveAsyncValue<T> on AsyncValue<T> {
  /// The live stream dropped after it had delivered data: the last data is
  /// still good to show while it reconnects.
  bool get isReconnecting => hasError && hasValue;
}

/// Puts the shared [ReconnectingBanner] above a student screen's body while
/// [reconnecting], and keeps [child] (the last data) on screen below it.
///
/// [child] stays the last entry of the column, so it keeps its state (scroll
/// position, text fields) when the banner comes and goes.
class ReconnectingBody extends StatelessWidget {
  const ReconnectingBody({
    super.key,
    required this.reconnecting,
    required this.child,
  });

  final bool reconnecting;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reconnecting) const ReconnectingBanner(),
        Expanded(child: child),
      ],
    );
  }
}
