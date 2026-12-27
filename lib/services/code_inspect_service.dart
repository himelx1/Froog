import '../models/design_node.dart';

class CodeInspectService {
  CodeInspectService._();

  static String _hex(int argb) {
    final r = ((argb >> 16) & 0xFF).toRadixString(16).padLeft(2, '0');
    final g = ((argb >> 8) & 0xFF).toRadixString(16).padLeft(2, '0');
    final b = (argb & 0xFF).toRadixString(16).padLeft(2, '0');
    return '#$r$g$b'.toUpperCase();
  }

  static String _flutterHex(int argb) =>
      '0x${argb.toRadixString(16).padLeft(8, '0').toUpperCase()}';

  static String toCss(DesignNode n) {
    final lines = <String>[
      '/* ${n.name} (${n.type.name}) */',
      'width: ${n.width.toStringAsFixed(0)}px;',
      'height: ${n.height.toStringAsFixed(0)}px;',
    ];
    if (n.opacity < 0.999) {
      lines.add('opacity: ${n.opacity.toStringAsFixed(2)};');
    }
    if (n.type == NodeType.text) {
      lines.add("font-family: '${n.fontFamily}', sans-serif;");
      lines.add('font-size: ${n.fontSize.toStringAsFixed(1)}px;');
      lines.add('font-weight: ${n.fontWeight};');
      lines.add('line-height: ${n.lineHeight.toStringAsFixed(2)};');
      if (n.letterSpacing.abs() > 0.01) {
        lines.add('letter-spacing: ${n.letterSpacing.toStringAsFixed(1)}px;');
      }
      lines.add('color: ${_hex(n.fill.color)};');
      lines.add('text-align: ${n.textAlign.name};');
    } else if (n.fill.enabled) {
      if (n.fill.type == FillType.solid) {
        lines.add('background: ${_hex(n.fill.color)};');
      } else if (n.fill.type == FillType.linearGradient) {
        lines.add(
          'background: linear-gradient(${n.fill.gradientAngleDeg.toStringAsFixed(0)}deg, ${_hex(n.fill.color)}, ${_hex(n.fill.gradientEndColor)});',
        );
      } else {
        lines.add(
          'background: radial-gradient(circle, ${_hex(n.fill.color)}, ${_hex(n.fill.gradientEndColor)});',
        );
      }
    }
    final cr = n.cornerRadius;
    if (cr.topLeft > 0 ||
        cr.topRight > 0 ||
        cr.bottomRight > 0 ||
        cr.bottomLeft > 0) {
      if (cr.uniform) {
        lines.add('border-radius: ${cr.topLeft.toStringAsFixed(0)}px;');
      } else {
        lines.add(
          'border-radius: ${cr.topLeft.toStringAsFixed(0)}px ${cr.topRight.toStringAsFixed(0)}px ${cr.bottomRight.toStringAsFixed(0)}px ${cr.bottomLeft.toStringAsFixed(0)}px;',
        );
      }
    }
    if (n.stroke.enabled) {
      final st = n.stroke.styleType == StrokeStyleType.dashed ? 'dashed' : 'solid';
      lines.add(
        'border: ${n.stroke.width.toStringAsFixed(1)}px $st ${_hex(n.stroke.color)};',
      );
    }
    if (n.shadow.enabled) {
      final inset = n.shadow.isInner ? 'inset ' : '';
      lines.add(
        'box-shadow: $inset${n.shadow.offsetX.toStringAsFixed(0)}px ${n.shadow.offsetY.toStringAsFixed(0)}px ${n.shadow.blur.toStringAsFixed(0)}px ${_hex(n.shadow.color)};',
      );
    }
    if (n.backgroundBlur > 0.1) {
      lines.add(
        'backdrop-filter: blur(${n.backgroundBlur.toStringAsFixed(1)}px);',
      );
    }
    if (n.rotation.abs() > 0.1) {
      lines.add('transform: rotate(${n.rotation.toStringAsFixed(1)}deg);');
    }
    if (n.type == NodeType.frame &&
        n.autoLayoutDirection != AutoLayoutDirection.none) {
      lines.add('display: flex;');
      lines.add(
        'flex-direction: ${n.autoLayoutDirection == AutoLayoutDirection.row ? 'row' : 'column'};',
      );
      lines.add('gap: ${n.autoLayoutGap.toStringAsFixed(0)}px;');
      lines.add(
        'padding: ${n.autoLayoutPadTop.toStringAsFixed(0)}px ${n.autoLayoutPadRight.toStringAsFixed(0)}px ${n.autoLayoutPadBottom.toStringAsFixed(0)}px ${n.autoLayoutPadLeft.toStringAsFixed(0)}px;',
      );
    }
    return lines.join('\n');
  }

  static String toFlutter(DesignNode n) {
    if (n.type == NodeType.text) {
      return "Text(\n"
          "  '${n.text.replaceAll("'", "\\'")}',\n"
          "  textAlign: TextAlign.${n.textAlign.name},\n"
          "  style: TextStyle(\n"
          "    fontFamily: '${n.fontFamily}',\n"
          "    fontSize: ${n.fontSize.toStringAsFixed(1)},\n"
          "    fontWeight: FontWeight.w${n.fontWeight},\n"
          "    height: ${n.lineHeight.toStringAsFixed(2)},\n"
          "    letterSpacing: ${n.letterSpacing.toStringAsFixed(1)},\n"
          "    color: Color(${_flutterHex(n.fill.color)}),\n"
          "  ),\n"
          ")";
    }
    final cr = n.cornerRadius;
    final radius = cr.uniform
        ? 'BorderRadius.circular(${cr.topLeft.toStringAsFixed(0)})'
        : 'BorderRadius.only('
            'topLeft: Radius.circular(${cr.topLeft.toStringAsFixed(0)}), '
            'topRight: Radius.circular(${cr.topRight.toStringAsFixed(0)}), '
            'bottomRight: Radius.circular(${cr.bottomRight.toStringAsFixed(0)}), '
            'bottomLeft: Radius.circular(${cr.bottomLeft.toStringAsFixed(0)}))';
    final deco = <String>[];
    if (n.fill.enabled && n.fill.type == FillType.solid) {
      deco.add('    color: Color(${_flutterHex(n.fill.color)}),');
    } else if (n.fill.enabled && n.fill.type == FillType.linearGradient) {
      deco.add(
        '    gradient: LinearGradient(colors: [Color(${_flutterHex(n.fill.color)}), Color(${_flutterHex(n.fill.gradientEndColor)})]),',
      );
    }
    deco.add('    borderRadius: $radius,');
    if (n.stroke.enabled) {
      deco.add(
        '    border: Border.all(color: Color(${_flutterHex(n.stroke.color)}), width: ${n.stroke.width.toStringAsFixed(1)}),',
      );
    }
    if (n.shadow.enabled && !n.shadow.isInner) {
      deco.add(
        '    boxShadow: [BoxShadow(color: Color(${_flutterHex(n.shadow.color)}), blurRadius: ${n.shadow.blur.toStringAsFixed(1)}, offset: Offset(${n.shadow.offsetX.toStringAsFixed(0)}, ${n.shadow.offsetY.toStringAsFixed(0)}))],',
      );
    }
    return 'Container(\n'
        '  width: ${n.width.toStringAsFixed(0)},\n'
        '  height: ${n.height.toStringAsFixed(0)},\n'
        '  decoration: BoxDecoration(\n'
        '${deco.join('\n')}\n'
        '  ),\n'
        ')';
  }
}
