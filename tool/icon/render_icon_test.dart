// Renders the qGo app icon and splash mark to PNGs with Flutter's own
// canvas, so no image tooling is needed.
//
//   flutter test tool/icon
//
// Then regenerate the platform resources:
//
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
//
// The mark is a bold, geometric lowercase "q" whose stem is a pair of
// crossed chopsticks; its shapes live in lib/core/widgets/qgo_mark.dart,
// shared with the in-app wordmark.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/widgets/qgo_mark.dart';

/// qGo cobalt, same value as `QgoColors.cobalt` in
/// `lib/core/theme/qgo_colors.dart`.
const _cobalt = Color(0xFF1F3FBF);
const _white = Color(0xFFFFFFFF);

/// Paints the mark in [color], centred at [centre], [unit] pixels per unit.
void _paintMark(
  Canvas canvas,
  Offset centre,
  double unit, {
  Color color = _white,
}) => paintQgoMark(canvas, at: centre, unit: unit, color: color);

Future<void> _writePng(
  String path,
  int size,
  void Function(Canvas canvas, double size) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paint(canvas, size.toDouble());
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('renders the qGo icon PNGs', (tester) async {
    await tester.runAsync(() async {
      // iOS / legacy launcher icon: full-bleed cobalt, mark about 62% tall.
      await _writePng('assets/icon/icon.png', 1024, (canvas, size) {
        canvas.drawRect(
          Rect.fromLTWH(0, 0, size, size),
          Paint()..color = _cobalt,
        );
        _paintMark(
          canvas,
          Offset(size / 2, size / 2),
          size * 0.62 / QgoMarkGeometry.height,
        );
      });

      // Android adaptive foreground: transparent, mark inside a circle of
      // 58% of the canvas (the guaranteed safe zone is 66/108 ≈ 61%).
      await _writePng('assets/icon/icon_foreground.png', 1024, (canvas, size) {
        _paintMark(
          canvas,
          Offset(size / 2, size / 2),
          size * 0.29 / QgoMarkGeometry.radius,
        );
      });

      // Splash marks: transparent, white, for the cobalt splash (both
      // themes use the same files).
      for (final (suffix, color) in [('', _white), ('_dark', _white)]) {
        // iOS and Android < 12.
        await _writePng('assets/icon/splash_logo$suffix.png', 512, (c, size) {
          _paintMark(
            c,
            Offset(size / 2, size / 2),
            size * 0.42 / QgoMarkGeometry.radius,
            color: color,
          );
        });

        // Android 12+: 1152 px canvas whose visible area is a centred circle
        // of 768 px; keep the mark well inside it.
        await _writePng(
          'assets/icon/splash_android12$suffix.png',
          1152,
          (c, size) => _paintMark(
            c,
            Offset(size / 2, size / 2),
            size * 0.25 / QgoMarkGeometry.radius,
            color: color,
          ),
        );
      }
    });

    for (final name in [
      'icon.png',
      'icon_foreground.png',
      'splash_logo.png',
      'splash_logo_dark.png',
      'splash_android12.png',
      'splash_android12_dark.png',
    ]) {
      expect(File('assets/icon/$name').existsSync(), isTrue, reason: name);
    }
  });
}
