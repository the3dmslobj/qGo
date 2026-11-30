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
// The mark is a bold lowercase "q" drawn from shapes (no font involved). Its
// bowl doubles as a clock face whose two hands form a check mark: "order
// ahead, pick up on time".
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// Brand indigo, same value as `kBrandSeed` in `lib/core/theme/app_theme.dart`.
const _brand = Color(0xFF3949AB);
const _white = Color(0xFFFFFFFF);

// Glyph geometry in "units": the bowl's outer radius is 1 and its centre is
// the origin. The glyph spans x -1..1 and y -1..1.85.
const _ring = 0.36; // Bowl and stem thickness.
const _descender = 1.85; // Bottom of the stem.
const _hand = 0.2; // Clock hand thickness.

/// Centre of the glyph's bounding box, so it can be centred optically.
const _glyphCentre = Offset(0, (_descender - 1) / 2);

/// Distance from [_glyphCentre] to the glyph's furthest point (the stem's
/// corners), used to fit it inside a circular safe zone.
final _glyphRadius = math.sqrt(1 + math.pow(1 + _glyphCentre.dy, 2));

/// Paints the white "q" mark centred at [centre], [unit] pixels per unit.
void _paintMark(Canvas canvas, Offset centre, double unit) {
  canvas
    ..save()
    ..translate(centre.dx, centre.dy)
    ..scale(unit)
    ..translate(-_glyphCentre.dx, -_glyphCentre.dy);

  final fill = Paint()
    ..color = _white
    ..isAntiAlias = true;

  // Bowl: a ring, drawn as the difference of two circles.
  final bowl = Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 1)),
    Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 1 - _ring)),
  );

  // Stem: flush with the bowl's top and right edge, rounded at the bottom.
  final stem = Path()
    ..addRRect(
      RRect.fromLTRBAndCorners(
        1 - _ring,
        -1,
        1,
        _descender,
        bottomLeft: const Radius.circular(_ring / 2),
        bottomRight: const Radius.circular(_ring / 2),
      ),
    );

  canvas.drawPath(Path.combine(PathOperation.union, bowl, stem), fill);

  // Clock hands forming a check mark: a short hand up-left and a long hand
  // up-right, meeting a little below the centre of the bowl.
  final hands = Paint()
    ..color = _white
    ..style = PaintingStyle.stroke
    ..strokeWidth = _hand
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;
  const vertex = Offset(-0.1, 0.26);
  Offset towards(double degrees, double length) {
    final r = degrees * math.pi / 180;
    return vertex + Offset(math.cos(r), math.sin(r)) * length;
  }

  canvas.drawPath(
    Path()
      ..moveTo(towards(225, 0.34).dx, towards(225, 0.34).dy)
      ..lineTo(vertex.dx, vertex.dy)
      ..lineTo(towards(-58, 0.7).dx, towards(-58, 0.7).dy),
    hands,
  );

  canvas.restore();
}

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
      // iOS / legacy launcher icon: full-bleed indigo, mark about 62% tall.
      await _writePng('assets/icon/icon.png', 1024, (canvas, size) {
        canvas.drawRect(
          Rect.fromLTWH(0, 0, size, size),
          Paint()..color = _brand,
        );
        _paintMark(canvas, Offset(size / 2, size / 2), size * 0.62 / 2.85);
      });

      // Android adaptive foreground: transparent, mark inside a circle of
      // 58% of the canvas (the guaranteed safe zone is 66/108 ≈ 61%).
      await _writePng('assets/icon/icon_foreground.png', 1024, (canvas, size) {
        _paintMark(
          canvas,
          Offset(size / 2, size / 2),
          size * 0.29 / _glyphRadius,
        );
      });

      // Splash mark (iOS and Android < 12): transparent, white mark only.
      await _writePng('assets/icon/splash_logo.png', 512, (canvas, size) {
        _paintMark(
          canvas,
          Offset(size / 2, size / 2),
          size * 0.42 / _glyphRadius,
        );
      });

      // Android 12+ splash icon: 1152 px canvas whose visible area is a
      // centred circle of 768 px; keep the mark well inside it.
      await _writePng('assets/icon/splash_android12.png', 1152, (canvas, size) {
        _paintMark(
          canvas,
          Offset(size / 2, size / 2),
          size * 0.25 / _glyphRadius,
        );
      });
    });

    for (final name in [
      'icon.png',
      'icon_foreground.png',
      'splash_logo.png',
      'splash_android12.png',
    ]) {
      expect(File('assets/icon/$name').existsSync(), isTrue, reason: name);
    }
  });
}
