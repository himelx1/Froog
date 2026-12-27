import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/design_node.dart';
import '../../theme/froog_theme.dart';

class FroogCanvasPainter extends CustomPainter {
  final List<DesignNode> nodes;
  final Set<String> selectedNodeIds;
  final String? primarySelectedId;
  final Offset pan;
  final double zoom;
  final int backgroundColor;
  final bool showGrid;
  final double gridSize;
  final bool showSafeArea;
  final bool showDistances;
  final double? snapGuideX;
  final double? snapGuideY;
  final Map<String, ui.Image> imageCache;
  final Map<String, PictureInfo> svgCache;

  FroogCanvasPainter({
    required this.nodes,
    required this.selectedNodeIds,
    required this.primarySelectedId,
    required this.pan,
    required this.zoom,
    required this.backgroundColor,
    required this.showGrid,
    required this.gridSize,
    required this.showSafeArea,
    required this.showDistances,
    required this.imageCache,
    required this.svgCache,
    this.snapGuideX,
    this.snapGuideY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Color(backgroundColor),
    );

    canvas.save();
    canvas.translate(pan.dx, pan.dy);
    canvas.scale(zoom, zoom);

    // Subtle canvas dot grid
    if (showGrid && zoom >= 0.4) {
      final step = math.max(12.0, gridSize * (zoom < 0.7 ? 2.0 : 1.0));
      final topLeft = -pan / zoom;
      final bottomRight = Offset(size.width, size.height) / zoom - pan / zoom;
      final startX = (topLeft.dx / step).floor() * step;
      final startY = (topLeft.dy / step).floor() * step;
      final dotPaint = Paint()
        ..color = Colors.white.withOpacity(0.055)
        ..style = PaintingStyle.fill;
      for (double x = startX; x <= bottomRight.dx; x += step) {
        for (double y = startY; y <= bottomRight.dy; y += step) {
          canvas.drawCircle(Offset(x, y), 1.0 / zoom, dotPaint);
        }
      }
    }

    // Frames & clipped children
    final frames = nodes.where((n) => n.type == NodeType.frame && n.visible);
    for (final frame in frames) {
      drawNodeStandalone(
        canvas: canvas,
        node: frame,
        imageCache: imageCache,
        svgCache: svgCache,
      );
      _drawFrameLabel(canvas, frame, selectedNodeIds.contains(frame.id));

      final children = nodes.where(
        (n) => n.parentFrameId == frame.id && n.visible && n.type != NodeType.frame,
      );
      if (frame.clipContent) {
        canvas.save();
        canvas.clipRRect(frame.cornerRadius.toRRect(frame.rect));
      }
      for (final child in children) {
        drawNodeStandalone(
          canvas: canvas,
          node: child,
          imageCache: imageCache,
          svgCache: svgCache,
        );
      }
      if (frame.frameGridType != FrameGridType.none) {
        _drawFrameLayoutGrid(canvas, frame);
      }
      if (showSafeArea && frame.height >= 600) {
        _drawSafeAreaGuides(canvas, frame);
      }
      if (frame.clipContent) {
        canvas.restore();
      }
    }

    // Top-level loose nodes
    final loose = nodes.where(
      (n) => n.type != NodeType.frame && n.parentFrameId == null && n.visible,
    );
    for (final node in loose) {
      drawNodeStandalone(
        canvas: canvas,
        node: node,
        imageCache: imageCache,
        svgCache: svgCache,
      );
    }

    // Center snap guides
    if (snapGuideX != null) {
      canvas.drawLine(
        Offset(snapGuideX!, -4000),
        Offset(snapGuideX!, 4000),
        Paint()
          ..color = FroogTheme.accent
          ..strokeWidth = 1.0 / zoom,
      );
    }
    if (snapGuideY != null) {
      canvas.drawLine(
        Offset(-4000, snapGuideY!),
        Offset(4000, snapGuideY!),
        Paint()
          ..color = FroogTheme.accent
          ..strokeWidth = 1.0 / zoom,
      );
    }

    // Smart px distance guides while dragging inside parent frame
    if (showDistances && primarySelectedId != null) {
      DesignNode? sel;
      for (final n in nodes) {
        if (n.id == primarySelectedId) {
          sel = n;
          break;
        }
      }
      if (sel != null && sel.parentFrameId != null) {
        DesignNode? parent;
        for (final n in nodes) {
          if (n.id == sel.parentFrameId) {
            parent = n;
            break;
          }
        }
        if (parent != null) {
          _drawDistanceMeasurements(canvas, sel, parent);
        }
      }
    }

    // Selection outlines (supports multi-select!)
    for (final n in nodes) {
      if (selectedNodeIds.contains(n.id) && n.visible) {
        _drawSelectionBox(canvas, n, isPrimary: n.id == primarySelectedId);
      }
    }

    canvas.restore();
  }

  void _drawFrameLayoutGrid(Canvas canvas, DesignNode frame) {
    final op = frame.frameGridOpacity.clamp(0.02, 0.5);
    final fillPaint = Paint()..color = FroogTheme.danger.withOpacity(op);
    final strokePaint = Paint()
      ..color = FroogTheme.danger.withOpacity(op * 1.4)
      ..strokeWidth = 1.0 / zoom;
    final count = frame.frameGridCount.clamp(2, 24);

    if (frame.frameGridType == FrameGridType.columns) {
      final gutter = 12.0;
      final totalGutters = gutter * (count - 1);
      final colW = (frame.width - totalGutters) / count;
      if (colW > 2) {
        for (int i = 0; i < count; i++) {
          final x = frame.x + i * (colW + gutter);
          canvas.drawRect(Rect.fromLTWH(x, frame.y, colW, frame.height), fillPaint);
        }
      }
    } else if (frame.frameGridType == FrameGridType.rows) {
      final gutter = 12.0;
      final totalGutters = gutter * (count - 1);
      final rowH = (frame.height - totalGutters) / count;
      if (rowH > 2) {
        for (int i = 0; i < count; i++) {
          final y = frame.y + i * (rowH + gutter);
          canvas.drawRect(Rect.fromLTWH(frame.x, y, frame.width, rowH), fillPaint);
        }
      }
    } else if (frame.frameGridType == FrameGridType.square) {
      final step = math.max(8.0, frame.width / count);
      for (double x = frame.x; x <= frame.x + frame.width; x += step) {
        canvas.drawLine(Offset(x, frame.y), Offset(x, frame.y + frame.height), strokePaint);
      }
      for (double y = frame.y; y <= frame.y + frame.height; y += step) {
        canvas.drawLine(Offset(frame.x, y), Offset(frame.x + frame.width, y), strokePaint);
      }
    }
  }

  void _drawDistanceMeasurements(Canvas canvas, DesignNode sel, DesignNode parent) {
    final inv = 1.0 / zoom;
    final linePaint = Paint()
      ..color = FroogTheme.danger
      ..strokeWidth = 1.1 * inv;

    final leftDist = (sel.x - parent.x).round();
    final topDist = (sel.y - parent.y).round();
    final rightDist = ((parent.x + parent.width) - (sel.x + sel.width)).round();
    final bottomDist = ((parent.y + parent.height) - (sel.y + sel.height)).round();

    void drawTag(Offset a, Offset b, String label) {
      canvas.drawLine(a, b, linePaint);
      final mid = (a + b) / 2;
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(color: Colors.white, fontSize: 9.0 * inv, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final box = Rect.fromCenter(
        center: mid,
        width: tp.width + 6 * inv,
        height: tp.height + 2 * inv,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(2 * inv)),
        Paint()..color = FroogTheme.danger,
      );
      tp.paint(canvas, Offset(box.left + 3 * inv, box.top + 1 * inv));
    }

    if (leftDist > 2) {
      drawTag(Offset(parent.x, sel.rect.center.dy), Offset(sel.x, sel.rect.center.dy), '$leftDist');
    }
    if (rightDist > 2) {
      drawTag(Offset(sel.rect.right, sel.rect.center.dy), Offset(parent.rect.right, sel.rect.center.dy), '$rightDist');
    }
    if (topDist > 2) {
      drawTag(Offset(sel.rect.center.dx, parent.y), Offset(sel.rect.center.dx, sel.y), '$topDist');
    }
    if (bottomDist > 2) {
      drawTag(Offset(sel.rect.center.dx, sel.rect.bottom), Offset(sel.rect.center.dx, parent.rect.bottom), '$bottomDist');
    }
  }

  void _drawFrameLabel(Canvas canvas, DesignNode frame, bool isSelected) {
    final tp = TextPainter(
      text: TextSpan(
        text: '${frame.name}  ${frame.width.toInt()}×${frame.height.toInt()}',
        style: TextStyle(
          color: isSelected ? FroogTheme.accent : FroogTheme.frameLabel,
          fontSize: 11.0 / zoom.clamp(0.45, 2.0),
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(frame.x, frame.y - tp.height - 6.0 / zoom.clamp(0.45, 2.0)),
    );
  }

  void _drawSafeAreaGuides(Canvas canvas, DesignNode frame) {
    final guidePaint = Paint()
      ..color = FroogTheme.accent.withOpacity(0.14)
      ..strokeWidth = 1.0 / zoom;
    canvas.drawLine(
      Offset(frame.x, frame.y + 44),
      Offset(frame.x + frame.width, frame.y + 44),
      guidePaint,
    );
    canvas.drawLine(
      Offset(frame.x, frame.y + frame.height - 34),
      Offset(frame.x + frame.width, frame.y + frame.height - 34),
      guidePaint,
    );
  }

  void _drawSelectionBox(Canvas canvas, DesignNode node, {required bool isPrimary}) {
    final invZoom = 1.0 / zoom;
    final center = node.rect.center;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(node.rotation * math.pi / 180.0);
    canvas.translate(-center.dx, -center.dy);

    final borderPaint = Paint()
      ..color = node.locked ? FroogTheme.warning : FroogTheme.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = (isPrimary ? 1.5 : 1.0) * invZoom;
    canvas.drawRect(node.rect, borderPaint);

    if (isPrimary && !node.locked) {
      final handleSize = 7.5 * invZoom;
      final fillPaint = Paint()..color = FroogTheme.textPrimary;
      for (final c in [
        node.rect.topLeft,
        node.rect.topRight,
        node.rect.bottomRight,
        node.rect.bottomLeft,
      ]) {
        final r = Rect.fromCenter(center: c, width: handleSize, height: handleSize);
        canvas.drawRect(r, fillPaint);
        canvas.drawRect(r, borderPaint);
      }

      final dimText = '${node.width.toInt()} × ${node.height.toInt()}';
      final tp = TextPainter(
        text: TextSpan(
          text: dimText,
          style: TextStyle(
            color: Colors.white,
            fontSize: 9.5 * invZoom,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pillRect = Rect.fromCenter(
        center: Offset(node.rect.center.dx, node.rect.bottom + 14.0 * invZoom),
        width: tp.width + 10.0 * invZoom,
        height: tp.height + 4.0 * invZoom,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pillRect, Radius.circular(3.0 * invZoom)),
        Paint()..color = FroogTheme.accent,
      );
      tp.paint(
        canvas,
        Offset(pillRect.left + 5.0 * invZoom, pillRect.top + 2.0 * invZoom),
      );
    }

    canvas.restore();
  }

  static BlendMode _toFlutterBlend(NodeBlendMode m) => switch (m) {
        NodeBlendMode.normal => BlendMode.srcOver,
        NodeBlendMode.multiply => BlendMode.multiply,
        NodeBlendMode.screen => BlendMode.screen,
        NodeBlendMode.overlay => BlendMode.overlay,
        NodeBlendMode.darken => BlendMode.darken,
        NodeBlendMode.lighten => BlendMode.lighten,
        NodeBlendMode.softLight => BlendMode.softLight,
      };

  static void drawNodeStandalone({
    required Canvas canvas,
    required DesignNode node,
    Map<String, ui.Image> imageCache = const {},
    Map<String, PictureInfo> svgCache = const {},
  }) {
    final rect = node.rect;
    final center = rect.center;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(node.rotation * math.pi / 180.0);
    canvas.scale(node.flipH ? -1.0 : 1.0, node.flipV ? -1.0 : 1.0);
    canvas.translate(-center.dx, -center.dy);

    final needsLayer = node.opacity < 0.999 ||
        node.layerBlur > 0.1 ||
        node.blendMode != NodeBlendMode.normal;
    if (needsLayer) {
      final layerPaint = Paint()
        ..color = Colors.white.withOpacity(node.opacity.clamp(0.0, 1.0))
        ..blendMode = _toFlutterBlend(node.blendMode);
      if (node.layerBlur > 0.1) {
        layerPaint.imageFilter = ui.ImageFilter.blur(
          sigmaX: node.layerBlur,
          sigmaY: node.layerBlur,
        );
      }
      canvas.saveLayer(rect.inflate(node.shadow.blur + node.layerBlur + 24), layerPaint);
    }

    final rrect = node.cornerRadius.toRRect(rect);

    // Optional frosted-glass background blur
    if (node.backgroundBlur > 0.2 && node.type == NodeType.rectangle) {
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.saveLayer(
        rect,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: node.backgroundBlur,
            sigmaY: node.backgroundBlur,
          ),
      );
      canvas.restore();
      canvas.restore();
    }

    // Outer Drop Shadow / Glow
    if (node.shadow.enabled &&
        !node.shadow.isInner &&
        node.type != NodeType.line &&
        node.type != NodeType.arrow) {
      final shadowPaint = Paint()
        ..color = Color(node.shadow.color)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, node.shadow.blur / 2);
      final shifted = rect.shift(
        node.shadow.isGlow
            ? Offset.zero
            : Offset(node.shadow.offsetX, node.shadow.offsetY),
      );
      if (node.type == NodeType.ellipse) {
        canvas.drawOval(shifted, shadowPaint);
      } else if (node.type == NodeType.polygon) {
        canvas.drawPath(_polygonPath(shifted, node.sides), shadowPaint);
      } else if (node.type == NodeType.star) {
        canvas.drawPath(_starPath(shifted, node.sides, node.starInnerRatio), shadowPaint);
      } else {
        canvas.drawRRect(node.cornerRadius.toRRect(shifted), shadowPaint);
      }
    }

    final fillPaint = _buildFillPaint(node, rect);

    switch (node.type) {
      case NodeType.frame:
      case NodeType.rectangle:
        if (node.fill.enabled) {
          canvas.drawRRect(rrect, fillPaint);
        }
        if (node.shadow.enabled && node.shadow.isInner) {
          _drawInnerShadow(canvas, rrect, node.shadow);
        }
        if (node.stroke.enabled) {
          _drawStroke(canvas, rect: rect, rrect: rrect, stroke: node.stroke);
        }
        break;

      case NodeType.ellipse:
        if (node.arcSweepDeg < 359.5 || node.donutInnerRatio > 0.01) {
          final arcPath = _ellipseArcPath(
            rect,
            node.arcStartDeg,
            node.arcSweepDeg,
            node.donutInnerRatio,
          );
          if (node.fill.enabled) canvas.drawPath(arcPath, fillPaint);
          if (node.stroke.enabled) {
            _drawStroke(canvas, rect: rect, customPath: arcPath, stroke: node.stroke);
          }
        } else {
          if (node.fill.enabled) canvas.drawOval(rect, fillPaint);
          if (node.stroke.enabled) {
            _drawStroke(canvas, rect: rect, ovalRect: rect, stroke: node.stroke);
          }
        }
        break;

      case NodeType.polygon:
        final poly = _polygonPath(rect, node.sides);
        if (node.fill.enabled) canvas.drawPath(poly, fillPaint);
        if (node.stroke.enabled) _drawStroke(canvas, rect: rect, customPath: poly, stroke: node.stroke);
        break;

      case NodeType.star:
        final star = _starPath(rect, node.sides, node.starInnerRatio);
        if (node.fill.enabled) canvas.drawPath(star, fillPaint);
        if (node.stroke.enabled) _drawStroke(canvas, rect: rect, customPath: star, stroke: node.stroke);
        break;

      case NodeType.path:
        if (node.pathPoints.length >= 2) {
          final bp = _bezierPath(rect, node.pathPoints, node.pathClosed);
          if (node.fill.enabled && node.pathClosed) {
            canvas.drawPath(bp, fillPaint);
          }
          if (node.stroke.enabled) {
            _drawStroke(canvas, rect: rect, customPath: bp, stroke: node.stroke);
          }
        }
        break;

      case NodeType.line:
        final linePaint = Paint()
          ..color = Color(node.stroke.enabled ? node.stroke.color : node.fill.color)
          ..strokeWidth = math.max(1.0, node.stroke.width)
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(rect.left, rect.center.dy),
          Offset(rect.right, rect.center.dy),
          linePaint,
        );
        break;

      case NodeType.arrow:
        final arrowColor = Color(node.stroke.enabled ? node.stroke.color : node.fill.color);
        final sw = math.max(1.5, node.stroke.width);
        final linePaint = Paint()
          ..color = arrowColor
          ..strokeWidth = sw
          ..strokeCap = StrokeCap.round;
        final headSize = math.max(8.0, sw * 3.5);
        final yMid = rect.center.dy;
        canvas.drawLine(Offset(rect.left, yMid), Offset(rect.right - headSize * 0.4, yMid), linePaint);
        final head = Path()
          ..moveTo(rect.right, yMid)
          ..lineTo(rect.right - headSize, yMid - headSize * 0.65)
          ..lineTo(rect.right - headSize, yMid + headSize * 0.65)
          ..close();
        canvas.drawPath(head, Paint()..color = arrowColor);
        break;

      case NodeType.text:
        final align = switch (node.textAlign) {
          NodeTextAlign.left => TextAlign.left,
          NodeTextAlign.center => TextAlign.center,
          NodeTextAlign.right => TextAlign.right,
        };
        final weight = switch (node.fontWeight) {
          <= 400 => FontWeight.w400,
          500 => FontWeight.w500,
          600 => FontWeight.w600,
          700 => FontWeight.w700,
          _ => FontWeight.w800,
        };
        final decorations = <TextDecoration>[];
        if (node.underline) decorations.add(TextDecoration.underline);
        if (node.strikethrough) decorations.add(TextDecoration.lineThrough);

        TextStyle style;
        try {
          style = GoogleFonts.getFont(
            node.fontFamily,
            color: Color(node.fill.color),
            fontSize: node.fontSize,
            fontWeight: weight,
            height: node.lineHeight,
            letterSpacing: node.letterSpacing,
            decoration: TextDecoration.combine(decorations),
          );
        } catch (_) {
          style = TextStyle(
            color: Color(node.fill.color),
            fontSize: node.fontSize,
            fontWeight: weight,
            height: node.lineHeight,
            letterSpacing: node.letterSpacing,
            decoration: TextDecoration.combine(decorations),
          );
        }
        final tp = TextPainter(
          text: TextSpan(text: node.formattedText, style: style),
          textAlign: align,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: math.max(10, rect.width));
        tp.paint(canvas, rect.topLeft);
        break;

      case NodeType.image:
        final img = node.imagePath != null ? imageCache[node.imagePath] : null;
        canvas.save();
        canvas.clipRRect(rrect);
        if (img != null) {
          final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
          final fit = switch (node.imageFit) {
            ImageFitMode.cover => BoxFit.cover,
            ImageFitMode.contain => BoxFit.contain,
            ImageFitMode.fill => BoxFit.fill,
          };
          final fitted = applyBoxFit(fit, src.size, rect.size);
          final dstRect = Alignment.center.inscribe(fitted.destination, rect);
          final srcRect = Alignment.center.inscribe(fitted.source, src);
          canvas.drawImageRect(img, srcRect, dstRect, Paint());
        } else {
          canvas.drawRect(rect, Paint()..color = FroogTheme.surfaceElevated);
        }
        canvas.restore();
        if (node.stroke.enabled) {
          _drawStroke(canvas, rect: rect, rrect: rrect, stroke: node.stroke);
        }
        break;

      case NodeType.icon:
        final svgInfo = svgCache[node.id];
        if (svgInfo != null) {
          canvas.save();
          canvas.translate(rect.left, rect.top);
          final sx = rect.width / math.max(1.0, svgInfo.size.width);
          final sy = rect.height / math.max(1.0, svgInfo.size.height);
          canvas.scale(sx, sy);
          canvas.saveLayer(
            Offset.zero & svgInfo.size,
            Paint()
              ..colorFilter = ColorFilter.mode(
                Color(node.fill.color),
                BlendMode.srcIn,
              ),
          );
          canvas.drawPicture(svgInfo.picture);
          canvas.restore();
          canvas.restore();
        } else {
          canvas.drawRRect(
            rrect,
            Paint()
              ..color = Color(node.fill.color).withOpacity(0.25)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        }
        break;
    }

    if (needsLayer) {
      canvas.restore();
    }
    canvas.restore();
  }

  static void _drawInnerShadow(Canvas canvas, RRect rrect, ShadowEffect shadow) {
    canvas.save();
    canvas.clipRRect(rrect);
    final outer = Path()..addRect(rrect.outerRect.inflate(shadow.blur * 2 + 40));
    final hole = Path()..addRRect(rrect.shift(Offset(shadow.offsetX, shadow.offsetY)));
    final diff = Path.combine(PathOperation.difference, outer, hole);
    canvas.drawPath(
      diff,
      Paint()
        ..color = Color(shadow.color)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.blur / 2),
    );
    canvas.restore();
  }

  static Path _polygonPath(Rect rect, int sides) {
    final n = sides.clamp(3, 12);
    final path = Path();
    final rx = rect.width / 2;
    final ry = rect.height / 2;
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    for (int i = 0; i < n; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / n;
      final pt = Offset(cx + math.cos(angle) * rx, cy + math.sin(angle) * ry);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  static Path _starPath(Rect rect, int points, double innerRatio) {
    final n = points.clamp(3, 12);
    final path = Path();
    final rx = rect.width / 2;
    final ry = rect.height / 2;
    final ir = innerRatio.clamp(0.15, 0.9);
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    for (int i = 0; i < n * 2; i++) {
      final angle = -math.pi / 2 + (math.pi * i) / n;
      final scale = i.isEven ? 1.0 : ir;
      final pt = Offset(
        cx + math.cos(angle) * rx * scale,
        cy + math.sin(angle) * ry * scale,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  static Paint _buildFillPaint(DesignNode node, Rect rect) {
    final p = Paint()..style = PaintingStyle.fill;
    if (node.fill.type == FillType.solid) {
      p.color = Color(node.fill.color);
    } else if (node.fill.type == FillType.linearGradient) {
      final rad = node.fill.gradientAngleDeg * math.pi / 180.0;
      final dx = math.cos(rad);
      final dy = math.sin(rad);
      p.shader = ui.Gradient.linear(
        rect.center - Offset(dx * rect.width / 2, dy * rect.height / 2),
        rect.center + Offset(dx * rect.width / 2, dy * rect.height / 2),
        [Color(node.fill.color), Color(node.fill.gradientEndColor)],
      );
    } else {
      p.shader = ui.Gradient.radial(
        rect.center,
        rect.longestSide / 2,
        [Color(node.fill.color), Color(node.fill.gradientEndColor)],
      );
    }
    return p;
  }

  static void _drawStroke(
    Canvas canvas, {
    required Rect rect,
    RRect? rrect,
    Rect? ovalRect,
    Path? customPath,
    required StrokeStyle stroke,
  }) {
    final paint = Paint()
      ..color = Color(stroke.color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke.width
      ..strokeCap = switch (stroke.cap) {
        NodeStrokeCap.butt => StrokeCap.butt,
        NodeStrokeCap.round => StrokeCap.round,
        NodeStrokeCap.square => StrokeCap.square,
      }
      ..strokeJoin = switch (stroke.join) {
        NodeStrokeJoin.miter => StrokeJoin.miter,
        NodeStrokeJoin.round => StrokeJoin.round,
        NodeStrokeJoin.bevel => StrokeJoin.bevel,
      };

    // Per-side borders for rectangles/frames
    if (rrect != null && !stroke.isAllSides) {
      if (stroke.sideTop) {
        canvas.drawLine(rect.topLeft, rect.topRight, paint);
      }
      if (stroke.sideRight) {
        canvas.drawLine(rect.topRight, rect.bottomRight, paint);
      }
      if (stroke.sideBottom) {
        canvas.drawLine(rect.bottomLeft, rect.bottomRight, paint);
      }
      if (stroke.sideLeft) {
        canvas.drawLine(rect.topLeft, rect.bottomLeft, paint);
      }
      return;
    }

    if (stroke.styleType == StrokeStyleType.solid) {
      if (customPath != null) {
        canvas.drawPath(customPath, paint);
      } else if (rrect != null) {
        canvas.drawRRect(rrect, paint);
      } else if (ovalRect != null) {
        canvas.drawOval(ovalRect, paint);
      }
      return;
    }

    final path = Path();
    if (customPath != null) {
      path.addPath(customPath, Offset.zero);
    } else if (rrect != null) {
      path.addRRect(rrect);
    } else if (ovalRect != null) {
      path.addOval(ovalRect);
    }
    const dashLen = 6.0;
    const gapLen = 4.0;
    for (final metric in path.computeMetrics()) {
      double dist = 0.0;
      while (dist < metric.length) {
        final next = math.min(dist + dashLen, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dashLen + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant FroogCanvasPainter oldDelegate) => true;

  static Path _bezierPath(Rect rect, List<BezierPoint> pts, bool closed) {
    final path = Path();
    if (pts.isEmpty) return path;
    final p0 = pts.first;
    path.moveTo(rect.left + p0.x * rect.width, rect.top + p0.y * rect.height);
    for (int i = 1; i < pts.length; i++) {
      final prev = pts[i - 1];
      final curr = pts[i];
      path.cubicTo(
        rect.left + prev.handleOutX * rect.width,
        rect.top + prev.handleOutY * rect.height,
        rect.left + curr.handleInX * rect.width,
        rect.top + curr.handleInY * rect.height,
        rect.left + curr.x * rect.width,
        rect.top + curr.y * rect.height,
      );
    }
    if (closed && pts.length >= 2) {
      final last = pts.last;
      path.cubicTo(
        rect.left + last.handleOutX * rect.width,
        rect.top + last.handleOutY * rect.height,
        rect.left + p0.handleInX * rect.width,
        rect.top + p0.handleInY * rect.height,
        rect.left + p0.x * rect.width,
        rect.top + p0.y * rect.height,
      );
      path.close();
    }
    return path;
  }

  static Path _ellipseArcPath(
    Rect rect,
    double startDeg,
    double sweepDeg,
    double donutInnerRatio,
  ) {
    final startRad = startDeg * math.pi / 180.0;
    final sweepRad = sweepDeg.clamp(1.0, 359.9) * math.pi / 180.0;
    final outer = Path();
    if (donutInnerRatio <= 0.01) {
      if (sweepDeg >= 359.5) {
        outer.addOval(rect);
      } else {
        outer.moveTo(rect.center.dx, rect.center.dy);
        outer.arcTo(rect, startRad, sweepRad, false);
        outer.close();
      }
      return outer;
    }
    final innerW = rect.width * donutInnerRatio.clamp(0.1, 0.9);
    final innerH = rect.height * donutInnerRatio.clamp(0.1, 0.9);
    final innerRect = Rect.fromCenter(
      center: rect.center,
      width: innerW,
      height: innerH,
    );
    final inner = Path();
    if (sweepDeg >= 359.5) {
      outer.addOval(rect);
      inner.addOval(innerRect);
    } else {
      outer.moveTo(rect.center.dx, rect.center.dy);
      outer.arcTo(rect, startRad, sweepRad, false);
      outer.close();
      inner.addOval(innerRect);
    }
    return Path.combine(PathOperation.difference, outer, inner);
  }
}
