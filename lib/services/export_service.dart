import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/design_node.dart';
import '../models/project_model.dart';
import '../widgets/canvas/canvas_painter.dart';

class ExportService {
  ExportService._();

  static String _hexRgb(int argb) {
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    return '#${r.toRadixString(16).padLeft(2, '0')}'
        '${g.toRadixString(16).padLeft(2, '0')}'
        '${b.toRadixString(16).padLeft(2, '0')}';
  }

  static double _alpha(int argb) => ((argb >> 24) & 0xFF) / 255.0;

  static Future<File> exportFrameToPng({
    required DesignNode frame,
    required List<DesignNode> allNodes,
    required Map<String, ui.Image> imageCache,
    double pixelRatio = 2.0,
  }) async {
    final w = math.max(1, (frame.width * pixelRatio).round());
    final h = math.max(1, (frame.height * pixelRatio).round());

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(pixelRatio, pixelRatio);
    canvas.translate(-frame.x, -frame.y);

    final children = allNodes
        .where((n) => n.parentFrameId == frame.id && n.visible)
        .toList();

    FroogCanvasPainter.drawNodeStandalone(
      canvas: canvas,
      node: frame,
      imageCache: imageCache,
    );
    if (frame.clipContent) {
      canvas.save();
      canvas.clipRRect(frame.cornerRadius.toRRect(frame.rect));
    }
    for (final child in children) {
      FroogCanvasPainter.drawNodeStandalone(
        canvas: canvas,
        node: child,
        imageCache: imageCache,
      );
    }
    if (frame.clipContent) {
      canvas.restore();
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw Exception('Failed to encode PNG bytes.');
    }

    final dir = await getTemporaryDirectory();
    final safeName = frame.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${dir.path}/${safeName}_${pixelRatio.toInt()}x.png');
    await file.writeAsBytes(byteData.buffer.asUint8List());
    return file;
  }

  static Future<File> exportFrameToSvg({
    required DesignNode frame,
    required List<DesignNode> allNodes,
  }) async {
    final sb = StringBuffer();
    final children = allNodes
        .where((n) => n.parentFrameId == frame.id && n.visible)
        .toList();

    sb.writeln(
      '<svg xmlns="http://www.w3.org/2000/svg" width="${frame.width.toStringAsFixed(1)}" height="${frame.height.toStringAsFixed(1)}" viewBox="0 0 ${frame.width.toStringAsFixed(1)} ${frame.height.toStringAsFixed(1)}">',
    );

    if (frame.fill.enabled) {
      sb.writeln(
        '  <rect x="0" y="0" width="${frame.width.toStringAsFixed(1)}" height="${frame.height.toStringAsFixed(1)}" rx="${frame.cornerRadius.topLeft.toStringAsFixed(1)}" fill="${_hexRgb(frame.fill.color)}" fill-opacity="${(_alpha(frame.fill.color) * frame.opacity).toStringAsFixed(2)}" />',
      );
    }

    for (final node in children) {
      final lx = node.x - frame.x;
      final ly = node.y - frame.y;
      final fillHex = _hexRgb(node.fill.color);
      final fillOp = (_alpha(node.fill.color) * node.opacity).toStringAsFixed(2);
      final strokeAttr = node.stroke.enabled
          ? ' stroke="${_hexRgb(node.stroke.color)}" stroke-width="${node.stroke.width.toStringAsFixed(1)}"'
          : '';
      switch (node.type) {
        case NodeType.rectangle:
        case NodeType.frame:
          sb.writeln(
            '  <rect x="${lx.toStringAsFixed(1)}" y="${ly.toStringAsFixed(1)}" width="${node.width.toStringAsFixed(1)}" height="${node.height.toStringAsFixed(1)}" rx="${node.cornerRadius.topLeft.toStringAsFixed(1)}" fill="${node.fill.enabled ? fillHex : 'none'}" fill-opacity="$fillOp"$strokeAttr />',
          );
          break;
        case NodeType.ellipse:
          final cx = lx + node.width / 2;
          final cy = ly + node.height / 2;
          sb.writeln(
            '  <ellipse cx="${cx.toStringAsFixed(1)}" cy="${cy.toStringAsFixed(1)}" rx="${(node.width / 2).toStringAsFixed(1)}" ry="${(node.height / 2).toStringAsFixed(1)}" fill="${node.fill.enabled ? fillHex : 'none'}" fill-opacity="$fillOp"$strokeAttr />',
          );
          break;
        case NodeType.polygon:
          final pts = _polygonSvgPoints(lx, ly, node.width, node.height, node.sides);
          sb.writeln(
            '  <polygon points="$pts" fill="${node.fill.enabled ? fillHex : 'none'}" fill-opacity="$fillOp"$strokeAttr />',
          );
          break;
        case NodeType.star:
          final pts = _starSvgPoints(
            lx,
            ly,
            node.width,
            node.height,
            node.sides,
            node.starInnerRatio,
          );
          sb.writeln(
            '  <polygon points="$pts" fill="${node.fill.enabled ? fillHex : 'none'}" fill-opacity="$fillOp"$strokeAttr />',
          );
          break;
        case NodeType.line:
          sb.writeln(
            '  <line x1="${lx.toStringAsFixed(1)}" y1="${(ly + node.height / 2).toStringAsFixed(1)}" x2="${(lx + node.width).toStringAsFixed(1)}" y2="${(ly + node.height / 2).toStringAsFixed(1)}" stroke="${_hexRgb(node.stroke.enabled ? node.stroke.color : node.fill.color)}" stroke-width="${math.max(1.0, node.stroke.width).toStringAsFixed(1)}" />',
          );
          break;
        case NodeType.arrow:
          final ac = _hexRgb(node.stroke.enabled ? node.stroke.color : node.fill.color);
          final sw = math.max(1.5, node.stroke.width);
          final hs = math.max(8.0, sw * 3.5);
          final ym = ly + node.height / 2;
          final x2 = lx + node.width;
          sb.writeln(
            '  <line x1="${lx.toStringAsFixed(1)}" y1="${ym.toStringAsFixed(1)}" x2="${(x2 - hs * 0.4).toStringAsFixed(1)}" y2="${ym.toStringAsFixed(1)}" stroke="$ac" stroke-width="${sw.toStringAsFixed(1)}" />',
          );
          sb.writeln(
            '  <polygon points="${x2.toStringAsFixed(1)},${ym.toStringAsFixed(1)} ${(x2 - hs).toStringAsFixed(1)},${(ym - hs * 0.65).toStringAsFixed(1)} ${(x2 - hs).toStringAsFixed(1)},${(ym + hs * 0.65).toStringAsFixed(1)}" fill="$ac" />',
          );
          break;
        case NodeType.text:
          final escaped = node.formattedText
              .replaceAll('&', '&amp;')
              .replaceAll('<', '&lt;')
              .replaceAll('>', '&gt;');
          sb.writeln(
            '  <text x="${lx.toStringAsFixed(1)}" y="${(ly + node.fontSize).toStringAsFixed(1)}" fill="$fillHex" fill-opacity="$fillOp" font-family="${node.fontFamily}, sans-serif" font-size="${node.fontSize.toStringAsFixed(1)}" font-weight="${node.fontWeight}" letter-spacing="${node.letterSpacing.toStringAsFixed(1)}">$escaped</text>',
          );
          break;
        case NodeType.icon:
          if (node.iconSvgRaw != null && node.iconSvgRaw!.isNotEmpty) {
            sb.writeln(
              '  <g transform="translate(${lx.toStringAsFixed(1)},${ly.toStringAsFixed(1)})">${node.iconSvgRaw!}</g>',
            );
          }
          break;
        case NodeType.image:
          sb.writeln(
            '  <rect x="${lx.toStringAsFixed(1)}" y="${ly.toStringAsFixed(1)}" width="${node.width.toStringAsFixed(1)}" height="${node.height.toStringAsFixed(1)}" rx="${node.cornerRadius.topLeft.toStringAsFixed(1)}" fill="#383838" />',
          );
          break;
      }
    }

    sb.writeln('</svg>');

    final dir = await getTemporaryDirectory();
    final safeName = frame.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${dir.path}/$safeName.svg');
    await file.writeAsString(sb.toString());
    return file;
  }

  static String _polygonSvgPoints(double x, double y, double w, double h, int sides) {
    final n = sides.clamp(3, 12);
    final cx = x + w / 2;
    final cy = y + h / 2;
    final rx = w / 2;
    final ry = h / 2;
    final list = <String>[];
    for (int i = 0; i < n; i++) {
      final a = -math.pi / 2 + (2 * math.pi * i) / n;
      list.add('${(cx + math.cos(a) * rx).toStringAsFixed(1)},${(cy + math.sin(a) * ry).toStringAsFixed(1)}');
    }
    return list.join(' ');
  }

  static String _starSvgPoints(double x, double y, double w, double h, int points, double innerRatio) {
    final n = points.clamp(3, 12);
    final cx = x + w / 2;
    final cy = y + h / 2;
    final rx = w / 2;
    final ry = h / 2;
    final ir = innerRatio.clamp(0.15, 0.9);
    final list = <String>[];
    for (int i = 0; i < n * 2; i++) {
      final a = -math.pi / 2 + (math.pi * i) / n;
      final sc = i.isEven ? 1.0 : ir;
      list.add('${(cx + math.cos(a) * rx * sc).toStringAsFixed(1)},${(cy + math.sin(a) * ry * sc).toStringAsFixed(1)}');
    }
    return list.join(' ');
  }

  static Future<File> exportProjectJson(FroogProject project) async {
    final dir = await getTemporaryDirectory();
    final safeName = project.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${dir.path}/$safeName.froog.json');
    await file.writeAsString(jsonEncode(project.toJson()));
    return file;
  }

  static FroogProject parseProjectJson(String rawJson) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    return FroogProject.fromJson(map);
  }

  static Future<void> shareFile(File file, String subject) async {
    await Share.shareXFiles([XFile(file.path)], subject: subject);
  }
}
