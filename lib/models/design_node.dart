import 'package:flutter/painting.dart';

enum NodeType {
  frame,
  rectangle,
  ellipse,
  line,
  arrow,
  polygon,
  star,
  text,
  image,
  icon,
}

enum FillType {
  solid,
  linearGradient,
  radialGradient,
}

enum StrokeStyleType {
  solid,
  dashed,
}

enum NodeTextAlign {
  left,
  center,
  right,
}

enum ImageFitMode {
  cover,
  contain,
  fill,
}

class FillStyle {
  final FillType type;
  final int color; // ARGB
  final int gradientEndColor; // ARGB
  final double gradientAngleDeg; // 0..360 for linear gradient
  final bool enabled;

  const FillStyle({
    this.type = FillType.solid,
    this.color = 0xFFFFFFFF,
    this.gradientEndColor = 0xFF0D99FF,
    this.gradientAngleDeg = 90.0,
    this.enabled = true,
  });

  FillStyle copyWith({
    FillType? type,
    int? color,
    int? gradientEndColor,
    double? gradientAngleDeg,
    bool? enabled,
  }) {
    return FillStyle(
      type: type ?? this.type,
      color: color ?? this.color,
      gradientEndColor: gradientEndColor ?? this.gradientEndColor,
      gradientAngleDeg: gradientAngleDeg ?? this.gradientAngleDeg,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'color': color,
        'gradientEndColor': gradientEndColor,
        'gradientAngleDeg': gradientAngleDeg,
        'enabled': enabled,
      };

  factory FillStyle.fromJson(Map<String, dynamic> json) => FillStyle(
        type: FillType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => FillType.solid,
        ),
        color: (json['color'] as num?)?.toInt() ?? 0xFFFFFFFF,
        gradientEndColor:
            (json['gradientEndColor'] as num?)?.toInt() ?? 0xFF0D99FF,
        gradientAngleDeg:
            (json['gradientAngleDeg'] as num?)?.toDouble() ?? 90.0,
        enabled: json['enabled'] as bool? ?? true,
      );
}

class StrokeStyle {
  final int color;
  final double width;
  final StrokeStyleType styleType;
  final bool enabled;

  const StrokeStyle({
    this.color = 0xFF444444,
    this.width = 1.0,
    this.styleType = StrokeStyleType.solid,
    this.enabled = false,
  });

  StrokeStyle copyWith({
    int? color,
    double? width,
    StrokeStyleType? styleType,
    bool? enabled,
  }) {
    return StrokeStyle(
      color: color ?? this.color,
      width: width ?? this.width,
      styleType: styleType ?? this.styleType,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'color': color,
        'width': width,
        'styleType': styleType.name,
        'enabled': enabled,
      };

  factory StrokeStyle.fromJson(Map<String, dynamic> json) => StrokeStyle(
        color: (json['color'] as num?)?.toInt() ?? 0xFF444444,
        width: (json['width'] as num?)?.toDouble() ?? 1.0,
        styleType: StrokeStyleType.values.firstWhere(
          (e) => e.name == json['styleType'],
          orElse: () => StrokeStyleType.solid,
        ),
        enabled: json['enabled'] as bool? ?? false,
      );
}

class ShadowEffect {
  final bool enabled;
  final int color;
  final double offsetX;
  final double offsetY;
  final double blur;
  final bool isGlow;

  const ShadowEffect({
    this.enabled = false,
    this.color = 0x66000000,
    this.offsetX = 0.0,
    this.offsetY = 6.0,
    this.blur = 14.0,
    this.isGlow = false,
  });

  ShadowEffect copyWith({
    bool? enabled,
    int? color,
    double? offsetX,
    double? offsetY,
    double? blur,
    bool? isGlow,
  }) {
    return ShadowEffect(
      enabled: enabled ?? this.enabled,
      color: color ?? this.color,
      offsetX: offsetX ?? this.offsetX,
      offsetY: offsetY ?? this.offsetY,
      blur: blur ?? this.blur,
      isGlow: isGlow ?? this.isGlow,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'color': color,
        'offsetX': offsetX,
        'offsetY': offsetY,
        'blur': blur,
        'isGlow': isGlow,
      };

  factory ShadowEffect.fromJson(Map<String, dynamic> json) => ShadowEffect(
        enabled: json['enabled'] as bool? ?? false,
        color: (json['color'] as num?)?.toInt() ?? 0x66000000,
        offsetX: (json['offsetX'] as num?)?.toDouble() ?? 0.0,
        offsetY: (json['offsetY'] as num?)?.toDouble() ?? 6.0,
        blur: (json['blur'] as num?)?.toDouble() ?? 14.0,
        isGlow: json['isGlow'] as bool? ?? false,
      );
}

class CornerRadius {
  final bool uniform;
  final double topLeft;
  final double topRight;
  final double bottomRight;
  final double bottomLeft;

  const CornerRadius({
    this.uniform = true,
    this.topLeft = 0.0,
    this.topRight = 0.0,
    this.bottomRight = 0.0,
    this.bottomLeft = 0.0,
  });

  const CornerRadius.all(double r)
      : uniform = true,
        topLeft = r,
        topRight = r,
        bottomRight = r,
        bottomLeft = r;

  CornerRadius copyWith({
    bool? uniform,
    double? topLeft,
    double? topRight,
    double? bottomRight,
    double? bottomLeft,
  }) {
    return CornerRadius(
      uniform: uniform ?? this.uniform,
      topLeft: topLeft ?? this.topLeft,
      topRight: topRight ?? this.topRight,
      bottomRight: bottomRight ?? this.bottomRight,
      bottomLeft: bottomLeft ?? this.bottomLeft,
    );
  }

  BorderRadius toBorderRadius() => BorderRadius.only(
        topLeft: Radius.circular(topLeft.clamp(0, 999)),
        topRight: Radius.circular(topRight.clamp(0, 999)),
        bottomRight: Radius.circular(bottomRight.clamp(0, 999)),
        bottomLeft: Radius.circular(bottomLeft.clamp(0, 999)),
      );

  RRect toRRect(Rect rect) => RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(topLeft.clamp(0, rect.shortestSide / 2)),
        topRight: Radius.circular(topRight.clamp(0, rect.shortestSide / 2)),
        bottomRight:
            Radius.circular(bottomRight.clamp(0, rect.shortestSide / 2)),
        bottomLeft: Radius.circular(bottomLeft.clamp(0, rect.shortestSide / 2)),
      );

  Map<String, dynamic> toJson() => {
        'uniform': uniform,
        'topLeft': topLeft,
        'topRight': topRight,
        'bottomRight': bottomRight,
        'bottomLeft': bottomLeft,
      };

  factory CornerRadius.fromJson(Map<String, dynamic> json) => CornerRadius(
        uniform: json['uniform'] as bool? ?? true,
        topLeft: (json['topLeft'] as num?)?.toDouble() ?? 0.0,
        topRight: (json['topRight'] as num?)?.toDouble() ?? 0.0,
        bottomRight: (json['bottomRight'] as num?)?.toDouble() ?? 0.0,
        bottomLeft: (json['bottomLeft'] as num?)?.toDouble() ?? 0.0,
      );
}

class DesignNode {
  final String id;
  final String name;
  final NodeType type;
  final String? parentFrameId;
  final String? groupId;

  final double x;
  final double y;
  final double width;
  final double height;
  final double rotation; // degrees
  final bool aspectLocked;
  final bool flipH;
  final bool flipV;
  final int sides; // for polygon/star

  final double opacity; // 0..1
  final bool visible;
  final bool locked;
  final bool clipContent;

  final CornerRadius cornerRadius;
  final FillStyle fill;
  final StrokeStyle stroke;
  final ShadowEffect shadow;
  final double layerBlur;

  // Text
  final String text;
  final String fontFamily;
  final double fontSize;
  final int fontWeight;
  final double lineHeight;
  final double letterSpacing;
  final NodeTextAlign textAlign;

  // Image
  final String? imagePath;
  final ImageFitMode imageFit;

  // CDN Icon
  final String? iconName;
  final String? iconSvgRaw;

  const DesignNode({
    required this.id,
    required this.name,
    required this.type,
    this.parentFrameId,
    this.groupId,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.rotation = 0.0,
    this.aspectLocked = false,
    this.flipH = false,
    this.flipV = false,
    this.sides = 6,
    this.opacity = 1.0,
    this.visible = true,
    this.locked = false,
    this.clipContent = true,
    this.cornerRadius = const CornerRadius(),
    this.fill = const FillStyle(),
    this.stroke = const StrokeStyle(),
    this.shadow = const ShadowEffect(),
    this.layerBlur = 0.0,
    this.text = 'Text',
    this.fontFamily = 'Poppins',
    this.fontSize = 16.0,
    this.fontWeight = 500,
    this.lineHeight = 1.3,
    this.letterSpacing = 0.0,
    this.textAlign = NodeTextAlign.left,
    this.imagePath,
    this.imageFit = ImageFitMode.cover,
    this.iconName,
    this.iconSvgRaw,
  });

  Rect get rect => Rect.fromLTWH(x, y, width, height);

  DesignNode copyWith({
    String? id,
    String? name,
    NodeType? type,
    Object? parentFrameId = _sentinel,
    Object? groupId = _sentinel,
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    bool? aspectLocked,
    bool? flipH,
    bool? flipV,
    int? sides,
    double? opacity,
    bool? visible,
    bool? locked,
    bool? clipContent,
    CornerRadius? cornerRadius,
    FillStyle? fill,
    StrokeStyle? stroke,
    ShadowEffect? shadow,
    double? layerBlur,
    String? text,
    String? fontFamily,
    double? fontSize,
    int? fontWeight,
    double? lineHeight,
    double? letterSpacing,
    NodeTextAlign? textAlign,
    Object? imagePath = _sentinel,
    ImageFitMode? imageFit,
    Object? iconName = _sentinel,
    Object? iconSvgRaw = _sentinel,
  }) {
    return DesignNode(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      parentFrameId: identical(parentFrameId, _sentinel)
          ? this.parentFrameId
          : parentFrameId as String?,
      groupId: identical(groupId, _sentinel) ? this.groupId : groupId as String?,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      aspectLocked: aspectLocked ?? this.aspectLocked,
      flipH: flipH ?? this.flipH,
      flipV: flipV ?? this.flipV,
      sides: sides ?? this.sides,
      opacity: opacity ?? this.opacity,
      visible: visible ?? this.visible,
      locked: locked ?? this.locked,
      clipContent: clipContent ?? this.clipContent,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      fill: fill ?? this.fill,
      stroke: stroke ?? this.stroke,
      shadow: shadow ?? this.shadow,
      layerBlur: layerBlur ?? this.layerBlur,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      fontWeight: fontWeight ?? this.fontWeight,
      lineHeight: lineHeight ?? this.lineHeight,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      textAlign: textAlign ?? this.textAlign,
      imagePath:
          identical(imagePath, _sentinel) ? this.imagePath : imagePath as String?,
      imageFit: imageFit ?? this.imageFit,
      iconName:
          identical(iconName, _sentinel) ? this.iconName : iconName as String?,
      iconSvgRaw: identical(iconSvgRaw, _sentinel)
          ? this.iconSvgRaw
          : iconSvgRaw as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'parentFrameId': parentFrameId,
        'groupId': groupId,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'rotation': rotation,
        'aspectLocked': aspectLocked,
        'flipH': flipH,
        'flipV': flipV,
        'sides': sides,
        'opacity': opacity,
        'visible': visible,
        'locked': locked,
        'clipContent': clipContent,
        'cornerRadius': cornerRadius.toJson(),
        'fill': fill.toJson(),
        'stroke': stroke.toJson(),
        'shadow': shadow.toJson(),
        'layerBlur': layerBlur,
        'text': text,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'fontWeight': fontWeight,
        'lineHeight': lineHeight,
        'letterSpacing': letterSpacing,
        'textAlign': textAlign.name,
        'imagePath': imagePath,
        'imageFit': imageFit.name,
        'iconName': iconName,
        'iconSvgRaw': iconSvgRaw,
      };

  factory DesignNode.fromJson(Map<String, dynamic> json) => DesignNode(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Layer',
        type: NodeType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => NodeType.rectangle,
        ),
        parentFrameId: json['parentFrameId'] as String?,
        groupId: json['groupId'] as String?,
        x: (json['x'] as num?)?.toDouble() ?? 0.0,
        y: (json['y'] as num?)?.toDouble() ?? 0.0,
        width: (json['width'] as num?)?.toDouble() ?? 100.0,
        height: (json['height'] as num?)?.toDouble() ?? 100.0,
        rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
        aspectLocked: json['aspectLocked'] as bool? ?? false,
        flipH: json['flipH'] as bool? ?? false,
        flipV: json['flipV'] as bool? ?? false,
        sides: (json['sides'] as num?)?.toInt() ?? 6,
        opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
        visible: json['visible'] as bool? ?? true,
        locked: json['locked'] as bool? ?? false,
        clipContent: json['clipContent'] as bool? ?? true,
        cornerRadius: json['cornerRadius'] != null
            ? CornerRadius.fromJson(
                json['cornerRadius'] as Map<String, dynamic>)
            : const CornerRadius(),
        fill: json['fill'] != null
            ? FillStyle.fromJson(json['fill'] as Map<String, dynamic>)
            : const FillStyle(),
        stroke: json['stroke'] != null
            ? StrokeStyle.fromJson(json['stroke'] as Map<String, dynamic>)
            : const StrokeStyle(),
        shadow: json['shadow'] != null
            ? ShadowEffect.fromJson(json['shadow'] as Map<String, dynamic>)
            : const ShadowEffect(),
        layerBlur: (json['layerBlur'] as num?)?.toDouble() ?? 0.0,
        text: json['text'] as String? ?? 'Text',
        fontFamily: json['fontFamily'] as String? ?? 'Poppins',
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? 16.0,
        fontWeight: (json['fontWeight'] as num?)?.toInt() ?? 500,
        lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.3,
        letterSpacing: (json['letterSpacing'] as num?)?.toDouble() ?? 0.0,
        textAlign: NodeTextAlign.values.firstWhere(
          (e) => e.name == json['textAlign'],
          orElse: () => NodeTextAlign.left,
        ),
        imagePath: json['imagePath'] as String?,
        imageFit: ImageFitMode.values.firstWhere(
          (e) => e.name == json['imageFit'],
          orElse: () => ImageFitMode.cover,
        ),
        iconName: json['iconName'] as String?,
        iconSvgRaw: json['iconSvgRaw'] as String?,
      );
}

const Object _sentinel = Object();
