import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The qGo mark: a lowercase "q" drawn as a steaming canteen bowl. The bowl
/// is the q's round body, the q's stem stands in it like a chopstick, and
/// three wisps of steam rise above the rim.
///
/// One definition, used by the in-app wordmark ([QgoMark]) and by
/// `tool/icon/render_icon_test.dart`, which paints the launcher icon and
/// splash PNGs from it.
///
/// Geometry is in "units": the bowl's radius is 1 and the rim's centre line
/// is the origin. Like a letter, the mark sits on a baseline at y = 1 (the
/// bowl's bottom), its x-height reaches y = -1 (the stem's top) and its
/// stem descends to y = [QgoMarkGeometry.descender].
abstract final class QgoMarkGeometry {
  /// Bowl and stem thickness.
  static const stem = 0.46;

  /// Bottom of the stem, below the baseline like a q's descender.
  static const descender = 1.85;

  /// Rim: across the bowl a little above its centre, so the bowl is deep
  /// and round like a q's body, and a little wider on the left, like a lip.
  static const rimY = -0.22;
  static const rimLeft = -1.1;
  static const rimHalfHeight = 0.14;

  /// Steam stroke thickness.
  static const steam = 0.21;

  /// Left, right, top and bottom of the whole mark.
  static const left = rimLeft;
  static const right = 1.0;
  static const top = -1.0;
  static const bottom = descender;

  static const width = right - left;
  static const height = bottom - top;

  /// Centre of the bounding box, for centring the mark optically.
  static const centre = Offset((left + right) / 2, (top + bottom) / 2);

  /// Distance from [centre] to the furthest point of the mark, for fitting
  /// it inside a circular safe zone (Android adaptive icons, splash).
  static final radius = [
    const Offset(right, bottom),
    const Offset(right, top),
    const Offset(left, rimY),
  ].map((p) => (p - centre).distance).reduce(math.max);
}

typedef _G = QgoMarkGeometry;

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

  // Bowl: the part of a circle below the rim, with a rounded rim on top.
  final bowl = Path.combine(
    PathOperation.intersect,
    Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 1)),
    Path()..addRect(const Rect.fromLTRB(-1, _G.rimY, 1, 1)),
  );
  final rim = Path()
    ..addRRect(
      RRect.fromLTRBR(
        _G.rimLeft,
        _G.rimY - _G.rimHalfHeight,
        _G.right,
        _G.rimY + _G.rimHalfHeight,
        const Radius.circular(_G.rimHalfHeight),
      ),
    );

  // Stem: flush with the bowl's right edge, from the x-height down through
  // the bowl, rounded at both ends like a chopstick.
  final stem = Path()
    ..addRRect(
      RRect.fromLTRBAndCorners(
        _G.right - _G.stem,
        _G.top,
        _G.right,
        _G.descender,
        topLeft: const Radius.circular(_G.stem / 2),
        topRight: const Radius.circular(_G.stem / 2),
        bottomLeft: const Radius.circular(_G.stem / 2),
        bottomRight: const Radius.circular(_G.stem / 2),
      ),
    );

  canvas.drawPath(
    Path.combine(
      PathOperation.union,
      Path.combine(PathOperation.union, bowl, rim),
      stem,
    ),
    fill,
  );

  // Steam: three gentle waves between the rim and the x-height, the middle
  // one tallest.
  final steam = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = _G.steam
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  for (final (x, top) in const [
    (-0.58, -0.86),
    (-0.16, -0.98),
    (0.26, -0.86),
  ]) {
    const bottom = -0.52;
    final h = bottom - top;
    canvas.drawPath(
      Path()
        ..moveTo(x, bottom)
        ..cubicTo(
          x + 0.12,
          bottom - h / 3,
          x - 0.12,
          bottom - h * 2 / 3,
          x,
          top,
        ),
      steam,
    );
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
      _RenderQgoMark(size, color);

  @override
  void updateRenderObject(BuildContext context, _RenderQgoMark renderObject) {
    renderObject
      ..fontSize = size
      ..color = color;
  }
}

class _RenderQgoMark extends RenderBox {
  _RenderQgoMark(this._fontSize, this._color);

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

  // The baseline is the bowl's bottom (y = 1), two units below the top.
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
