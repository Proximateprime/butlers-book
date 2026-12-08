import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'appliance_diagrams.dart';

/// Colours for a diagram, taken from the app theme.
class DiagramPalette {
  const DiagramPalette({
    required this.ink,
    required this.muted,
    required this.body,
    required this.fixture,
    required this.highlight,
    required this.locked,
    required this.labelBackground,
    required this.labelText,
  });

  factory DiagramPalette.of(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DiagramPalette(
      ink: scheme.onSurface.withValues(alpha: 0.85),
      muted: scheme.onSurfaceVariant,
      body: dark ? const Color(0xFF2A3033) : const Color(0xFFF7F8FA),
      fixture: dark ? const Color(0xFF384045) : const Color(0xFFE6E9EE),
      highlight: dark ? const Color(0xFF6FA8FF) : const Color(0xFF2F6FED),
      locked: dark ? const Color(0xFFFFB077) : const Color(0xFFC25418),
      labelBackground: scheme.inverseSurface,
      labelText: scheme.onInverseSurface,
    );
  }

  /// Light-on-dark outline for the camera view.
  static const camera = DiagramPalette(
    ink: Color(0xE6FFFFFF),
    muted: Color(0x99FFFFFF),
    body: Color(0x00000000),
    fixture: Color(0x22FFFFFF),
    highlight: Color(0xFF7DD3FC),
    locked: Color(0xFFFFB077),
    labelBackground: Color(0xE61B2430),
    labelText: Color(0xFFF4F7FA),
  );

  final Color ink;
  final Color muted;
  final Color body;
  final Color fixture;
  final Color highlight;
  final Color locked;
  final Color labelBackground;
  final Color labelText;
}

/// Where the square diagram sits inside a painted area.
class DiagramFrame {
  DiagramFrame(Size size, {this.padding = 6})
      : side = math.max(0, math.min(size.width, size.height) - padding * 2),
        origin = Offset(
          (size.width - math.min(size.width, size.height)) / 2 + padding,
          (size.height - math.min(size.width, size.height)) / 2 + padding,
        );

  final double padding;
  final double side;
  final Offset origin;

  Offset point(Offset fraction) =>
      origin + Offset(fraction.dx * side, fraction.dy * side);

  Rect rect(Rect fraction) => Rect.fromLTRB(
        origin.dx + fraction.left * side,
        origin.dy + fraction.top * side,
        origin.dx + fraction.right * side,
        origin.dy + fraction.bottom * side,
      );

  Offset toFraction(Offset local) => Offset(
        side == 0 ? 0 : (local.dx - origin.dx) / side,
        side == 0 ? 0 : (local.dy - origin.dy) / side,
      );
}

/// Offset a part is drawn at for an explode amount from 0 to 1.
Offset partShift(DiagramPart part, double explode) =>
    part.canExplode ? part.explode * explode : Offset.zero;

/// Topmost non-shell part under a point, honouring the explode amount.
DiagramPart? hitTestDiagram(
  ApplianceDiagram diagram,
  Offset fraction, {
  double explode = 0,
}) {
  for (final part in diagram.parts.reversed) {
    if (part.role == DiagramPartRole.shell) continue;
    final bounds = part.bounds.shift(partShift(part, explode)).inflate(0.015);
    if (bounds.contains(fraction)) return part;
  }
  return null;
}

/// Draws one diagram: highlighted parts, exploded parts and locked parts.
class ApplianceDiagramPainter extends CustomPainter {
  ApplianceDiagramPainter({
    required this.diagram,
    required this.highlighted,
    required this.palette,
    this.explode = 0,
    this.pulse = 0,
    this.selectedPartId,
    this.showLabels = true,
    this.outlineOnly = false,
    this.labelStyle,
  });

  /// Base text style for callouts, usually the theme's label style.
  final TextStyle? labelStyle;

  final ApplianceDiagram diagram;
  final Set<String> highlighted;
  final DiagramPalette palette;

  /// 0 = assembled, 1 = fully exploded.
  final double explode;

  /// 1 at the start of the highlight animation, 0 at rest.
  final double pulse;

  /// Part the user tapped, labelled even when not highlighted.
  final String? selectedPartId;
  final bool showLabels;

  /// Camera view: strokes only, no solid fills.
  final bool outlineOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = DiagramFrame(size);
    if (frame.side <= 0) return;

    // Fixed parts first, then the parts that move, so a pulled-out part
    // sits on top with its ghost and leader line under it.
    for (final part in diagram.parts) {
      if (explode > 0 && part.canExplode) continue;
      _drawPart(canvas, frame, part);
    }
    if (explode > 0) {
      for (final part in diagram.parts) {
        if (!part.canExplode) continue;
        _drawGhost(canvas, frame, part);
      }
      for (final part in diagram.parts) {
        if (!part.canExplode) continue;
        _drawShadow(canvas, frame, part);
        _drawPart(canvas, frame, part);
      }
    }

    // Highlights go on top so a target behind a door still shows.
    for (final part in diagram.parts) {
      if (!highlighted.contains(part.id)) continue;
      if (part.isLocked) {
        _drawLockedHighlight(canvas, frame, part);
      } else {
        _withSwing(
            canvas, frame, part, () => _drawHighlight(canvas, frame, part));
      }
    }

    if (!showLabels) return;
    final labelled = <DiagramPart>[
      for (final part in diagram.parts)
        if (highlighted.contains(part.id) || part.id == selectedPartId) part,
    ];
    final placed = <Rect>[];
    for (final part in labelled) {
      _drawLabel(canvas, frame, part, placed);
    }
  }

  Path _shapePath(DiagramFrame frame, DiagramShape shape, Offset shift) {
    final r = frame.rect(shape.rect.shift(shift));
    switch (shape.kind) {
      case DiagramShapeKind.rect:
      case DiagramShapeKind.grid:
      case DiagramShapeKind.zigzag:
        return Path()
          ..addRRect(
            RRect.fromRectAndRadius(
                r, Radius.circular(shape.radius * frame.side)),
          );
      case DiagramShapeKind.oval:
        return Path()..addOval(r);
      case DiagramShapeKind.stroke:
        final path = Path();
        final pts = [for (final p in shape.points) frame.point(p + shift)];
        if (pts.isEmpty) return path;
        path.moveTo(pts.first.dx, pts.first.dy);
        if (pts.length == 2 || !shape.smooth) {
          for (final p in pts.skip(1)) {
            path.lineTo(p.dx, p.dy);
          }
        } else if (pts.length == 2) {
          path.lineTo(pts[1].dx, pts[1].dy);
        } else {
          // Smooth curve through the points.
          for (var i = 1; i < pts.length - 1; i++) {
            final mid = Offset(
              (pts[i].dx + pts[i + 1].dx) / 2,
              (pts[i].dy + pts[i + 1].dy) / 2,
            );
            path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
          }
          path.lineTo(pts.last.dx, pts.last.dy);
        }
        return path;
    }
  }

  void _drawShape(
    Canvas canvas,
    DiagramFrame frame,
    DiagramShape shape,
    Offset shift, {
    required Color fill,
    required Color stroke,
    double strokeWidth = 1.4,
    bool dashed = false,
  }) {
    final path = _shapePath(frame, shape, shift);
    if (shape.kind == DiagramShapeKind.stroke) {
      final width = math.max(1.5, shape.strokeWidth * frame.side);
      if (!outlineOnly) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = width + strokeWidth * 2
            ..color = stroke,
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = outlineOnly ? math.max(1.5, width * 0.35) : width
          ..color = outlineOnly ? stroke : fill,
      );
      return;
    }
    if (!outlineOnly && fill.a > 0) {
      canvas.drawPath(path, Paint()..color = fill);
    }
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = stroke;
    if (dashed) {
      _drawDashed(canvas, path, strokePaint);
    } else {
      canvas.drawPath(path, strokePaint);
    }
    final r = frame.rect(shape.rect.shift(shift));
    if (shape.kind == DiagramShapeKind.grid) {
      final p = Paint()
        ..color = stroke.withValues(alpha: stroke.a * 0.55)
        ..strokeWidth = 1;
      final cols = math.max(3, (r.width / 9).floor());
      for (var i = 1; i < cols; i++) {
        final x = r.left + r.width * i / cols;
        canvas.drawLine(Offset(x, r.top + 1), Offset(x, r.bottom - 1), p);
      }
      if (r.height > 14) {
        final rows = math.max(2, (r.height / 9).floor());
        for (var i = 1; i < rows; i++) {
          final y = r.top + r.height * i / rows;
          canvas.drawLine(Offset(r.left + 1, y), Offset(r.right - 1, y), p);
        }
      }
    } else if (shape.kind == DiagramShapeKind.zigzag) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = stroke;
      final path = Path();
      final vertical = r.height > r.width;
      const turns = 7;
      for (var i = 0; i <= turns; i++) {
        if (vertical) {
          final y = r.top + 3 + (r.height - 6) * i / turns;
          final x = i.isEven ? r.left + 3 : r.right - 3;
          i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
        } else {
          final x = r.left + 3 + (r.width - 6) * i / turns;
          final y = i.isEven ? r.top + 3 : r.bottom - 3;
          i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, p);
    }
  }

  /// A door swings on its left hinge as it explodes: it narrows as it moves.
  bool _swings(DiagramPart part) =>
      part.translucent && part.canExplode && explode > 0;

  void _withSwing(
    Canvas canvas,
    DiagramFrame frame,
    DiagramPart part,
    VoidCallback draw,
  ) {
    if (!_swings(part)) {
      draw();
      return;
    }
    final hinge = frame.point(
      Offset(part.bounds.left, part.bounds.center.dy) +
          partShift(part, explode),
    );
    canvas.save();
    canvas.translate(hinge.dx, hinge.dy);
    canvas.scale(1 - 0.75 * explode, 1);
    canvas.translate(-hinge.dx, -hinge.dy);
    draw();
    canvas.restore();
  }

  void _drawShadow(Canvas canvas, DiagramFrame frame, DiagramPart part) {
    if (outlineOnly) return;
    _withSwing(canvas, frame, part, () {
      final shift = partShift(part, explode) + const Offset(0.008, 0.012);
      final paint = Paint()
        ..color = const Color(0xFF000000).withValues(alpha: 0.16 * explode)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      for (final s in part.shapes) {
        if (s.kind == DiagramShapeKind.stroke) continue;
        canvas.drawPath(_shapePath(frame, s, shift), paint);
      }
    });
  }

  void _drawPart(Canvas canvas, DiagramFrame frame, DiagramPart part) {
    _withSwing(canvas, frame, part, () => _drawPartBody(canvas, frame, part));
  }

  void _drawPartBody(Canvas canvas, DiagramFrame frame, DiagramPart part) {
    final shift = partShift(part, explode);
    switch (part.role) {
      case DiagramPartRole.shell:
        for (final s in part.shapes) {
          _drawShape(
            canvas,
            frame,
            s,
            shift,
            fill: palette.body,
            stroke: palette.ink,
            strokeWidth: 1.8,
          );
        }
      case DiagramPartRole.fixture:
        for (final s in part.shapes) {
          _drawShape(
            canvas,
            frame,
            s,
            shift,
            fill: palette.fixture,
            stroke: palette.ink,
            strokeWidth: 1.2,
          );
        }
      case DiagramPartRole.removable:
        final fill = part.translucent
            ? palette.fixture.withValues(alpha: 0.35)
            : palette.fixture;
        for (final s in part.shapes) {
          _drawShape(
            canvas,
            frame,
            s,
            shift,
            fill: fill,
            stroke: palette.ink,
            strokeWidth: 1.5,
          );
        }
      case DiagramPartRole.panel:
        for (final s in part.shapes) {
          _drawShape(
            canvas,
            frame,
            s,
            shift,
            fill: palette.muted.withValues(alpha: 0.10),
            stroke: palette.ink,
            strokeWidth: 1.2,
          );
          // Screw heads say "this is held shut".
          final r = frame.rect(s.rect).deflate(5);
          final screw = Paint()..color = palette.muted;
          for (final c in [
            r.topLeft,
            r.topRight,
            r.bottomLeft,
            r.bottomRight
          ]) {
            canvas.drawCircle(c, 1.8, screw);
          }
        }
      case DiagramPartRole.behindPanel:
        for (final s in part.shapes) {
          _drawShape(
            canvas,
            frame,
            s,
            shift,
            fill: const Color(0x00000000),
            stroke: palette.muted.withValues(alpha: 0.55),
            strokeWidth: 1,
            dashed: true,
          );
        }
    }
  }

  void _drawGhost(Canvas canvas, DiagramFrame frame, DiagramPart part) {
    final ghost = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = palette.muted.withValues(alpha: 0.5 * explode);
    for (final s in part.shapes) {
      _drawDashed(canvas, _shapePath(frame, s, Offset.zero), ghost);
    }
    final from = frame.point(part.centre);
    final to = frame.point(part.centre + partShift(part, explode));
    if ((to - from).distance < 6) return;
    final lead = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color =
          (highlighted.contains(part.id) ? palette.highlight : palette.muted)
              .withValues(alpha: 0.9 * explode);
    _drawDashed(
        canvas,
        Path()
          ..moveTo(from.dx, from.dy)
          ..lineTo(to.dx, to.dy),
        lead);
    _drawArrowHead(canvas, from, to, lead.color);
  }

  void _drawHighlight(Canvas canvas, DiagramFrame frame, DiagramPart part) {
    final shift = partShift(part, explode);
    final glowWidth = 6 + 10 * pulse;
    for (final s in part.shapes) {
      final path = _shapePath(frame, s, shift);
      if (s.kind == DiagramShapeKind.stroke) {
        final width = math.max(2.0, s.strokeWidth * frame.side);
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = width + glowWidth
            ..color = palette.highlight.withValues(alpha: 0.22),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = outlineOnly ? math.max(2.5, width * 0.45) : width
            ..color = palette.highlight.withValues(alpha: 0.85),
        );
        continue;
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = glowWidth
          ..color = palette.highlight.withValues(alpha: 0.22),
      );
      canvas.drawPath(
        path,
        Paint()..color = palette.highlight.withValues(alpha: 0.28),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = palette.highlight,
      );
    }
  }

  void _drawLockedHighlight(
    Canvas canvas,
    DiagramFrame frame,
    DiagramPart part,
  ) {
    for (final s in part.shapes) {
      final path = _shapePath(frame, s, Offset.zero);
      canvas.drawPath(
        path,
        Paint()..color = palette.locked.withValues(alpha: 0.14),
      );
      _drawDashed(
        canvas,
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = palette.locked,
      );
    }
    _drawLock(canvas, frame.point(part.centre), palette.locked);
  }

  void _drawLock(Canvas canvas, Offset centre, Color color) {
    final body = Rect.fromCenter(
      center: centre + const Offset(0, 3),
      width: 14,
      height: 11,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body.inflate(2.5), const Radius.circular(4)),
      Paint()..color = palette.labelBackground.withValues(alpha: 0.85),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(2)),
      Paint()..color = color,
    );
    canvas.drawArc(
      Rect.fromCenter(
          center: centre - const Offset(0, 3), width: 9, height: 10),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color,
    );
  }

  void _drawLabel(
    Canvas canvas,
    DiagramFrame frame,
    DiagramPart part,
    List<Rect> placed,
  ) {
    final shift = part.isLocked ? Offset.zero : partShift(part, explode);
    final bounds = frame.rect(part.bounds.shift(shift));
    final painter = TextPainter(
      text: TextSpan(
        text: part.label,
        style: (labelStyle ?? const TextStyle()).copyWith(
          color: palette.labelText,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: math.max(60, frame.side * 0.55));
    final w = painter.width + 12;
    final h = painter.height + 8;
    final area = Rect.fromLTWH(
      frame.origin.dx,
      frame.origin.dy,
      frame.side,
      frame.side,
    );
    Rect candidate(Offset topLeft) => Rect.fromLTWH(
          topLeft.dx.clamp(area.left, math.max(area.left, area.right - w)),
          topLeft.dy.clamp(area.top, math.max(area.top, area.bottom - h)),
          w,
          h,
        );
    final tries = [
      candidate(Offset(bounds.center.dx - w / 2, bounds.bottom + 8)),
      candidate(Offset(bounds.center.dx - w / 2, bounds.top - h - 8)),
      candidate(Offset(bounds.right + 8, bounds.center.dy - h / 2)),
      candidate(Offset(bounds.left - w - 8, bounds.center.dy - h / 2)),
    ];
    var box = tries.first;
    for (final t in tries) {
      if (!placed.any((p) => p.overlaps(t)) && !t.overlaps(bounds.deflate(2))) {
        box = t;
        break;
      }
    }
    placed.add(box);
    final accent = part.isLocked ? palette.locked : palette.highlight;
    final anchor = _closestPointOnRect(bounds, box.center);
    canvas.drawLine(
      anchor,
      _closestPointOnRect(box, anchor),
      Paint()
        ..strokeWidth = 1.4
        ..color = accent,
    );
    canvas.drawCircle(anchor, 2.6, Paint()..color = accent);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(6)),
      Paint()..color = palette.labelBackground,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = accent,
    );
    painter.paint(canvas, box.topLeft + const Offset(6, 4));
  }

  static Offset _closestPointOnRect(Rect r, Offset p) => Offset(
        p.dx.clamp(r.left, r.right),
        p.dy.clamp(r.top, r.bottom),
      );

  void _drawArrowHead(Canvas canvas, Offset from, Offset to, Color color) {
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const size = 7.0;
    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - size * math.cos(angle - 0.45),
        to.dy - size * math.sin(angle - 0.45),
      )
      ..lineTo(
        to.dx - size * math.cos(angle + 0.45),
        to.dy - size * math.sin(angle + 0.45),
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawDashed(Canvas canvas, Path path, Paint paint) {
    const dash = 5.0, gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(ApplianceDiagramPainter old) =>
      old.diagram != diagram ||
      old.explode != explode ||
      old.pulse != pulse ||
      old.selectedPartId != selectedPartId ||
      old.showLabels != showLabels ||
      old.outlineOnly != outlineOnly ||
      old.labelStyle != labelStyle ||
      old.palette != palette ||
      old.highlighted.length != highlighted.length ||
      !old.highlighted.containsAll(highlighted);
}
