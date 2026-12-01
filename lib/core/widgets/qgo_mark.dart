import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The qGo mark: a bold, geometric lowercase "q" whose stem is a pair of
/// chopsticks crossed in a shallow X. The crossing sits behind the ring, so
/// a narrow V shows above it and an upturned V below.
///
/// One definition, used by the in-app wordmark ([QgoMark]) and by
/// `tool/icon/render_icon_test.dart`, which paints the launcher icon and
/// splash PNGs from it.
///
/// Geometry is in "units": the ring's outer radius is 1 and its centre is
/// the origin. Like a letter, the mark sits on a baseline at y = 1, its
/// x-height reaches y = -1 (the chopsticks' top) and the chopsticks descend
/// to y = [QgoMarkGeometry.descender].
abstract final class QgoMarkGeometry {
  /// Ring thickness.
  static const stroke = 0.44;

  /// Bottom of the chopsticks, below the baseline like a q's descender.
  static const descender = 1.85;

  /// Chopsticks: x of each stick's centre line at the top and at the tip.
  /// Mirrored, so they cross halfway down.
  static const sticks = [(0.6, 0.9), (0.9, 0.6)];

  /// Each stick's thickness at the held end (top) and at the tip.
  static const stickTop = 0.26;
  static const stickTip = 0.2;

  /// Left, right, top and bottom of the whole mark.
  static const left = -1.0;
  static const right = 0.9 + stickTop / 2;
  static const top = -1.0;
  static const bottom = descender;

  static const width = right - left;
  static const height = bottom - top;

  /// Centre of the bounding box, for centring the mark optically.
  static const centre = Offset((left + right) / 2, (top + bottom) / 2);

  /// Distance from [centre] to the furthest point of the mark, for fitting
  /// it inside a circular safe zone (Android adaptive icons, splash).
  static final radius = [
    const Offset(right, top),
    const Offset(right, bottom),
    const Offset(left, 0),
  ].map((p) => (p - centre).distance).reduce(math.max);
}

typedef _G = QgoMarkGeometry;

/// One chopstick from [topX] (held end, at the x-height) to [tipX] (tip, at
/// the descender), tapering from [_G.stickTop] to [_G.stickTip], as three
/// shapes: the body and two round end caps.
List<Path> _chopstick(double topX, double tipX) {
  const rt = _G.stickTop / 2;
  const rb = _G.stickTip / 2;
  // End-cap centres sit inside the mark's bounds, so the caps touch them.
  final top = Offset(topX, _G.top + rt);
  final tip = Offset(tipX, _G.descender - rb);
  final d = tip - top;
  final across = Offset(-d.dy, d.dx) / d.distance; // Unit normal.
  return [
    Path()
      ..moveTo((top + across * rt).dx, (top + across * rt).dy)
      ..lineTo((tip + across * rb).dx, (tip + across * rb).dy)
      ..lineTo((tip - across * rb).dx, (tip - across * rb).dy)
      ..lineTo((top - across * rt).dx, (top - across * rt).dy)
      ..close(),
    Path()..addOval(Rect.fromCircle(center: top, radius: rt)),
    Path()..addOval(Rect.fromCircle(center: tip, radius: rb)),
  ];
}

/// Paints the mark in [color], with the point [anchor] of the mark (in units)
/// at [at] on the canvas and [unit] pixels per unit.
void paintQgoMark(
  Canvas canvas, {
  required Offset at,
  required double unit,
  required Color color,
  Offset anchor = QgoMarkGeometry.centre,
}) {
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..scale(unit)
    ..translate(-anchor.dx, -anchor.dy);

  final fill = Paint()
    ..color = color
    ..isAntiAlias = true;

  canvas.drawPath(
    Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 1)),
      Path()
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: 1 - _G.stroke)),
    ),
    fill,
  );
  // Drawn piece by piece in the same colour: no need to merge the shapes
  // (merging thin overlapping paths can drop pieces).
  for (final (topX, tipX) in _G.sticks) {
    for (final part in _chopstick(topX, tipX)) {
      canvas.drawPath(part, fill);
    }
  }

  canvas.restore();
}

/// The mark as a widget, laid out like a letter: [size] is the font size it
/// should match, and it reports an alphabetic baseline, so in a
/// `Row(crossAxisAlignment: CrossAxisAlignment.baseline)` it lines up with
/// the text beside it.
class QgoMark extends LeafRenderObjectWidget {
  const QgoMark({super.key, required this.size, required this.color});

  /// Font size of the text the mark sits next to.
  final double size;
  final Color color;

  /// The mark's x-height as a share of the font size, matched to Plus
  /// Jakarta Sans ExtraBold.
  static const xHeight = 0.54;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderQgoMark(size, color);

  @override
  void updateRenderObject(BuildContext context, RenderQgoMark renderObject) {
    renderObject
      ..fontSize = size
      ..color = color;
  }
}

/// Lays out and paints [QgoMark].
class RenderQgoMark extends RenderBox {
  /// Creates the render object for a mark matching [fontSize].
  RenderQgoMark(this._fontSize, this._color);

  double _fontSize;
  set fontSize(double value) {
    if (value == _fontSize) return;
    _fontSize = value;
    markNeedsLayout();
  }

  Color _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  // Two units of x-height.
  double get _unit => _fontSize * QgoMark.xHeight / 2;

  Size get _natural =>
      Size(QgoMarkGeometry.width * _unit, QgoMarkGeometry.height * _unit);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_natural);

  @override
  void performLayout() => size = computeDryLayout(constraints);

  @override
  double computeMinIntrinsicWidth(double height) => _natural.width;

  @override
  double computeMaxIntrinsicWidth(double height) => _natural.width;

  @override
  double computeMinIntrinsicHeight(double width) => _natural.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _natural.height;

  // The baseline is the ring's bottom (y = 1), two units below the top.
  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) =>
      (1 - QgoMarkGeometry.top) * _unit;

  @override
  void paint(PaintingContext context, Offset offset) {
    paintQgoMark(
      context.canvas,
      at: offset,
      unit: _unit,
      color: _color,
      anchor: const Offset(QgoMarkGeometry.left, QgoMarkGeometry.top),
    );
  }
}
