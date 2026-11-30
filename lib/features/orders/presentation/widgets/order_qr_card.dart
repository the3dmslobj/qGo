import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/tokens.dart';
import '../../domain/order.dart';

/// The pickup QR code the counter scans, with the order number to read out
/// if the scanner is down.
///
/// The code always sits on white (dark on light scans reliably), even in dark
/// mode.
class OrderQrCard extends StatelessWidget {
  const OrderQrCard({super.key, required this.order});

  final Order order;

  /// Preferred QR edge length; it only shrinks on very narrow screens.
  static const double qrSize = 240;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(borderRadius: Radii.card),
      child: Padding(
        padding: const EdgeInsets.all(Gap.lg),
        child: Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final size = math.min(
                  qrSize,
                  constraints.maxWidth - 2 * Gap.md,
                );
                return Semantics(
                  container: true,
                  image: true,
                  label: 'Pickup QR code for order ${order.orderNo}',
                  child: ExcludeSemantics(
                    child: Container(
                      padding: const EdgeInsets.all(Gap.md),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.all(
                          Radius.circular(Radii.md),
                        ),
                      ),
                      child: QrImageView(
                        // Keyed by its data, which QrImageView keeps private.
                        key: ValueKey(order.qrToken),
                        data: order.qrToken,
                        size: size,
                        padding: EdgeInsets.zero,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Colors.black,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: Gap.lg),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                order.displayNumber,
                semanticsLabel: 'Order number ${order.orderNo}',
                style: theme.textTheme.displayMedium?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: Gap.xs),
            Text(
              'Show this at the counter',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
