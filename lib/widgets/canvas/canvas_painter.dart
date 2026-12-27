import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/design_node.dart';
import '../../theme/froog_theme.dart';

class FroogCanvasPainter extends CustomPainter {
  final List<DesignNode> nodes;
  final String? selectedNodeId;
  final Offset pan;
  final double zoom;
  final int backgroundColor;
  final bool showGrid;
  final double gridSize;
  final bool showSafeArea;
  final double? snapGuideX;
  final double? snapGuideY;
  final Map<String, ui.Image> imageCache;
  final Map<String, PictureInfo> svgCache;

  FroogCanvasPainter({
    required this.nodes,
    required this.selectedNodeId,
    required this.pan,
    required this.zoom,
    required this.backgroundColor,
    required this.showGrid,
    required this.gridSize,
    required this.showSafeArea,
    required this.imageCache,
    required this.svgCache,
    this.snapGuideX,
    this.snapGuideY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Background void
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Color(backgroundColor),
    );

    canvas.save();
    canvas.translate(pan.dx, pan.dy);
    canvas.scale(zoom, zoom);

    // 2. Subtle dot grid in canvas space
    if (showGrid && zoom >= 0.45) {
      final step = math.max(8.0, gridSize * (zoom < 0.7 ? 2.0 : 1.0));
      final topLeft = -pan / zoom;
      final bottomRight = Offset(size.width, size.height) / zoom - pan / zoom;
      final startX = (topLeft.dx / step).floor() * step;
      final startY = (topLeft.dy / step).floor() * step;
      final dotPaint = Paint()
        ..color = Colors.white.withOpacity(0.06)
        ..style = PaintingStyle.fill;
      for (double x = startX; x <= bottomRight.dx; x += step) {
        for (double y = startY; y <= bottomRight.dy; y += step) {
          canvas.drawCircle(Offset(x, y), 1.0 / zoom, dotPaint);
        }
      }
    }

    // 3. Render frames & their clipped children, plus loose top-level nodes
    final frames = nodes.where((n) => n.type == NodeType.frame && n.visible);
    for (final frame in frames) {
      drawNodeStandalone(
        canvas: canvas,
        node: frame,
        imageCache: imageCache,
        svgCache: svgCache,
      );

      // Frame label above frame
      _drawFrameLabel(canvas, frame, frame.id == selectedNodeId);

      // Clip children inside frame if enabled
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
      if (showSafeArea && frame.height >= 600) {
        _drawSafeAreaGuides(canvas, frame);
      }
      if (frame.clipContent) {
        canvas.restore();
      }
    }

    // Top-level non-frame nodes (orphans)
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

    // 4. Snap guides during active drag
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

    // 5. Selection outline + resize/rotate handles
    if (selectedNodeId != null) {
      DesignNode? sel;
      for (final n in nodes) {
        if (n.id == selectedNodeId && n.visible) {
          sel = n;
          break;
        }
      }
      if (sel != null) {
        _drawSelectionBox(canvas, sel);
      }
    }

    canvas.restore();
  }

  void _drawFrameLabel(Canvas canvas, DesignNode frame, bool isSelected) {
    final tp = TextPainter(
      text: TextSpan(
        text: '${frame.name}  ·  ${frame.width.toInt()}×${frame.height.toInt()}',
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
      ..color = FroogTheme.accent.withOpacity(0.18)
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

  void _drawSelectionBox(Canvas canvas, DesignNode node) {
    final invZoom = 1.0 / zoom;
    final center = node.rect.center;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(node.rotation * math.pi / 180.0);
    canvas.translate(-center.dx, -center.dy);

    final borderPaint = Paint()
      ..color = node.locked ? FroogTheme.warning : FroogTheme.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * invZoom;
    canvas.drawRect(node.rect, borderPaint);

    if (!node.locked) {
      final handleSize = 8.0 * invZoom;
      final fillPaint = Paint()..color = FroogTheme.textPrimary;
      final corners = [
        node.rect.topLeft,
        node.rect.topRight,
        node.rect.bottomRight,
        node.rect.bottomLeft,
      ];
      for (final c in corners) {
        final r = Rect.fromCenter(center: c, width: handleSize, height: handleSize);
        canvas.drawRect(r, fillPaint);
        canvas.drawRect(r, borderPaint);
      }

      // Dimension pill below selection
      final dimText = '${node.width.toInt()} × ${node.height.toInt()}';
      final tp = TextPainter(
        text: TextSpan(
          text: dimText,
          style: TextStyle(
            color: Colors.white,
            fontSize: 10.0 * invZoom,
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

  /// Shared standalone renderer reused by PNG ExportService for exact WYSIWYG.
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
    canvas.translate(-center.dx, -center.dy);

    final needsLayer = node.opacity < 0.999 || node.layerBlur > 0.1;
    if (needsLayer) {
      final layerPaint = Paint()
        ..color = Colors.white.withOpacity(node.opacity.clamp(0.0, 1.0));
      if (node.layerBlur > 0.1) {
        layerPaint.imageFilter = ui.ImageFilter.blur(
          sigmaX: node.layerBlur,
          sigmaY: node.layerBlur,
        );
      }
      canvas.saveLayer(rect.inflate(node.shadow.blur + node.layerBlur + 24), layerPaint);
    }

    final rrect = node.cornerRadius.toRRect(rect);

    // Shadow / Glow
    if (node.shadow.enabled && node.type != NodeType.line) {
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
        if (node.stroke.enabled) {
          _drawStroke(canvas, rrect: rrect, stroke: node.stroke);
        }
        break;

      case NodeType.ellipse:
        if (node.fill.enabled) {
          canvas.drawOval(rect, fillPaint);
        }
        if (node.stroke.enabled) {
          _drawStroke(canvas, ovalRect: rect, stroke: node.stroke);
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
        final tp = TextPainter(
          text: TextSpan(
            text: node.text,
            style: TextStyle(
              color: Color(node.fill.color),
              fontFamily: node.fontFamily,
              fontSize: node.fontSize,
              fontWeight: weight,
              height: node.lineHeight,
              letterSpacing: node.letterSpacing,
            ),
          ),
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
          _drawStroke(canvas, rrect: rrect, stroke: node.stroke);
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
    RRect? rrect,
    Rect? ovalRect,
    required StrokeStyle stroke,
  }) {
    final paint = Paint()
      ..color = Color(stroke.color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke.width;

    if (stroke.styleType == StrokeStyleType.solid) {
      if (rrect != null) {
        canvas.drawRRect(rrect, paint);
      } else if (ovalRect != null) {
        canvas.drawOval(ovalRect, paint);
      }
      return;
    }

    // Dashed stroke via path metrics
    final path = Path();
    if (rrect != null) {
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
}
