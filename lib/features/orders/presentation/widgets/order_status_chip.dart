import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/widgets/tone_chip.dart';
import '../../domain/order_status.dart';

/// The one place order statuses get their colour, so students and staff
/// always see the same "Ready" green.
extension OrderStatusStyle on OrderStatus {
  StatusTone get tone => switch (this) {
    OrderStatus.placed || OrderStatus.accepted => StatusTone.info,
    OrderStatus.preparing => StatusTone.warning,
    OrderStatus.ready => StatusTone.success,
    OrderStatus.collected => StatusTone.neutral,
    OrderStatus.cancelled || OrderStatus.noShow => StatusTone.danger,
  };

  IconData get icon => switch (this) {
    OrderStatus.placed => PhosphorIconsRegular.receipt,
    OrderStatus.accepted => PhosphorIconsRegular.thumbsUp,
    OrderStatus.preparing => PhosphorIconsRegular.cookingPot,
    OrderStatus.ready => PhosphorIconsRegular.checkCircle,
    OrderStatus.collected => PhosphorIconsRegular.checks,
    OrderStatus.cancelled => PhosphorIconsRegular.xCircle,
    OrderStatus.noShow => PhosphorIconsRegular.userMinus,
  };
}

class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) =>
      ToneChip(label: status.label, tone: status.tone, icon: status.icon);
}
