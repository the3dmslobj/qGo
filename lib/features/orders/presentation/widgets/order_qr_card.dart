import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../domain/order.dart';

/// The pickup QR code the counter scans, with the order number to read out
/// if the scanner is down.
///
/// The whole card is white with ink text in both themes: dark on light scans
/// reliably, and the counter can read the number at a glance.
class OrderQrCard extends StatelessWidget {
  const OrderQrCard({super.key, required this.order});

  final Order order;

  /// Preferred QR edge length; it only shrinks on very narrow screens.
  static const double qrSize = 240;

  static const Color _ink = Color(0xFF0B0D12);
  static const Color _muted = Color(0xFF5B6270);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.card,
        side: BorderSide(color: context.qgo.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, Gap.xl),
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
                    child: Padding(
                      padding: const EdgeInsets.all(Gap.md),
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
            const SizedBox(height: Gap.md),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                order.displayNumber,
                semanticsLabel: 'Order number ${order.orderNo}',
                style: theme.textTheme.displayLarge?.copyWith(
                  color: _ink,
                  fontSize: 56,
                ),
              ),
            ),
            const SizedBox(height: Gap.xs),
            Text(
              'Show this at the counter',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(color: _muted),
            ),
          ],
        ),
      ),
    );
  }
}
