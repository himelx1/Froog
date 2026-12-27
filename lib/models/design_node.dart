import 'package:flutter/painting.dart';

enum NodeType {
  frame,
  rectangle,
  ellipse,
  line,
  arrow,
  polygon,
  star,
  path,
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

enum NodeStrokeCap {
  butt,
  round,
  square,
}

enum NodeStrokeJoin {
  miter,
  round,
  bevel,
}

enum NodeStrokeAlign {
  center,
  inside,
  outside,
}

enum NodeTextAlign {
  left,
  center,
  right,
}

enum TextCaseMode {
  none,
  uppercase,
  lowercase,
  capitalize,
}

enum NodeBlendMode {
  normal,
  multiply,
  screen,
  overlay,
  darken,
  lighten,
  softLight,
}

enum FrameGridType {
  none,
  columns,
  rows,
  square,
}

enum ImageFitMode {
  cover,
  contain,
  fill,
}

enum ConstraintH {
  left,
  right,
  leftRight,
  center,
  scale,
}

enum ConstraintV {
  top,
  bottom,
  topBottom,
  center,
  scale,
}

enum AutoLayoutDirection {
  none,
  row,
  column,
}

enum AutoLayoutAlign {
  start,
  center,
  end,
  spaceBetween,
}

enum BooleanOp {
  union,
  subtract,
  intersect,
  exclude,
}

class BezierPoint {
  final double x; // normalized 0..1 relative to node box
  final double y; // normalized 0..1 relative to node box
  final double handleInX;
  final double handleInY;
  final double handleOutX;
  final double handleOutY;

  const BezierPoint({
    required this.x,
    required this.y,
    double? handleInX,
    double? handleInY,
    double? handleOutX,
    double? handleOutY,
  })  : handleInX = handleInX ?? x,
        handleInY = handleInY ?? y,
        handleOutX = handleOutX ?? x,
        handleOutY = handleOutY ?? y;

  BezierPoint copyWith({
    double? x,
    double? y,
    double? handleInX,
    double? handleInY,
    double? handleOutX,
    double? handleOutY,
  }) {
    return BezierPoint(
      x: x ?? this.x,
      y: y ?? this.y,
      handleInX: handleInX ?? this.handleInX,
      handleInY: handleInY ?? this.handleInY,
      handleOutX: handleOutX ?? this.handleOutX,
      handleOutY: handleOutY ?? this.handleOutY,
    );
  }

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'inX': handleInX,
        'inY': handleInY,
        'outX': handleOutX,
        'outY': handleOutY,
      };

  factory BezierPoint.fromJson(Map<String, dynamic> json) {
    final x = (json['x'] as num?)?.toDouble() ?? 0.0;
    final y = (json['y'] as num?)?.toDouble() ?? 0.0;
    return BezierPoint(
      x: x,
      y: y,
      handleInX: (json['inX'] as num?)?.toDouble() ?? x,
      handleInY: (json['inY'] as num?)?.toDouble() ?? y,
      handleOutX: (json['outX'] as num?)?.toDouble() ?? x,
      handleOutY: (json['outY'] as num?)?.toDouble() ?? y,
    );
  }
}

class ImageAdjustments {
  final double brightness; // -1.0 .. 1.0
  final double contrast; // -1.0 .. 1.0
  final double saturation; // -1.0 .. 1.0

  const ImageAdjustments({
    this.brightness = 0.0,
    this.contrast = 0.0,
    this.saturation = 0.0,
  });

  bool get isDefault =>
      brightness.abs() < 0.001 &&
      contrast.abs() < 0.001 &&
      saturation.abs() < 0.001;

  ImageAdjustments copyWith({
    double? brightness,
    double? contrast,
    double? saturation,
  }) {
    return ImageAdjustments(
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
    );
  }

  Map<String, dynamic> toJson() => {
        'brightness': brightness,
        'contrast': contrast,
        'saturation': saturation,
      };

  factory ImageAdjustments.fromJson(Map<String, dynamic> json) =>
      ImageAdjustments(
        brightness: (json['brightness'] as num?)?.toDouble() ?? 0.0,
        contrast: (json['contrast'] as num?)?.toDouble() ?? 0.0,
        saturation: (json['saturation'] as num?)?.toDouble() ?? 0.0,
      );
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
  final NodeStrokeCap cap;
  final NodeStrokeJoin join;
  final NodeStrokeAlign align;
  final bool enabled;
  // Per-side border toggles (used for rectangles/frames/images)
  final bool sideTop;
  final bool sideRight;
  final bool sideBottom;
  final bool sideLeft;

  const StrokeStyle({
    this.color = 0xFF444444,
    this.width = 1.0,
    this.styleType = StrokeStyleType.solid,
    this.cap = NodeStrokeCap.round,
    this.join = NodeStrokeJoin.round,
    this.align = NodeStrokeAlign.center,
    this.enabled = false,
    this.sideTop = true,
    this.sideRight = true,
    this.sideBottom = true,
    this.sideLeft = true,
  });

  bool get isAllSides => sideTop && sideRight && sideBottom && sideLeft;

  StrokeStyle copyWith({
    int? color,
    double? width,
    StrokeStyleType? styleType,
    NodeStrokeCap? cap,
    NodeStrokeJoin? join,
    NodeStrokeAlign? align,
    bool? enabled,
    bool? sideTop,
    bool? sideRight,
    bool? sideBottom,
    bool? sideLeft,
  }) {
    return StrokeStyle(
      color: color ?? this.color,
      width: width ?? this.width,
      styleType: styleType ?? this.styleType,
      cap: cap ?? this.cap,
      join: join ?? this.join,
      align: align ?? this.align,
      enabled: enabled ?? this.enabled,
      sideTop: sideTop ?? this.sideTop,
      sideRight: sideRight ?? this.sideRight,
      sideBottom: sideBottom ?? this.sideBottom,
      sideLeft: sideLeft ?? this.sideLeft,
    );
  }

  Map<String, dynamic> toJson() => {
        'color': color,
        'width': width,
        'styleType': styleType.name,
        'cap': cap.name,
        'join': join.name,
        'align': align.name,
        'enabled': enabled,
        'sideTop': sideTop,
        'sideRight': sideRight,
        'sideBottom': sideBottom,
        'sideLeft': sideLeft,
      };

  factory StrokeStyle.fromJson(Map<String, dynamic> json) => StrokeStyle(
        color: (json['color'] as num?)?.toInt() ?? 0xFF444444,
        width: (json['width'] as num?)?.toDouble() ?? 1.0,
        styleType: StrokeStyleType.values.firstWhere(
          (e) => e.name == json['styleType'],
          orElse: () => StrokeStyleType.solid,
        ),
        cap: NodeStrokeCap.values.firstWhere(
          (e) => e.name == json['cap'],
          orElse: () => NodeStrokeCap.round,
        ),
        join: NodeStrokeJoin.values.firstWhere(
          (e) => e.name == json['join'],
          orElse: () => NodeStrokeJoin.round,
        ),
        align: NodeStrokeAlign.values.firstWhere(
          (e) => e.name == json['align'],
          orElse: () => NodeStrokeAlign.center,
        ),
        enabled: json['enabled'] as bool? ?? false,
        sideTop: json['sideTop'] as bool? ?? true,
        sideRight: json['sideRight'] as bool? ?? true,
        sideBottom: json['sideBottom'] as bool? ?? true,
        sideLeft: json['sideLeft'] as bool? ?? true,
      );
}

class ShadowEffect {
  final bool enabled;
  final int color;
  final double offsetX;
  final double offsetY;
  final double blur;
  final bool isGlow;
  final bool isInner;

  const ShadowEffect({
    this.enabled = false,
    this.color = 0x66000000,
    this.offsetX = 0.0,
    this.offsetY = 6.0,
    this.blur = 14.0,
    this.isGlow = false,
    this.isInner = false,
  });

  ShadowEffect copyWith({
    bool? enabled,
    int? color,
    double? offsetX,
    double? offsetY,
    double? blur,
    bool? isGlow,
    bool? isInner,
  }) {
    return ShadowEffect(
      enabled: enabled ?? this.enabled,
      color: color ?? this.color,
      offsetX: offsetX ?? this.offsetX,
      offsetY: offsetY ?? this.offsetY,
      blur: blur ?? this.blur,
      isGlow: isGlow ?? this.isGlow,
      isInner: isInner ?? this.isInner,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'color': color,
        'offsetX': offsetX,
        'offsetY': offsetY,
        'blur': blur,
        'isGlow': isGlow,
        'isInner': isInner,
      };

  factory ShadowEffect.fromJson(Map<String, dynamic> json) => ShadowEffect(
        enabled: json['enabled'] as bool? ?? false,
        color: (json['color'] as num?)?.toInt() ?? 0x66000000,
        offsetX: (json['offsetX'] as num?)?.toDouble() ?? 0.0,
        offsetY: (json['offsetY'] as num?)?.toDouble() ?? 6.0,
        blur: (json['blur'] as num?)?.toDouble() ?? 14.0,
        isGlow: json['isGlow'] as bool? ?? false,
        isInner: json['isInner'] as bool? ?? false,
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
  final double rotation;
  final bool aspectLocked;
  final bool flipH;
  final bool flipV;
  final int sides; // polygon/star
  final double starInnerRatio; // 0.15..0.90

  // Ellipse arc / donut
  final double arcStartDeg;
  final double arcSweepDeg;
  final double donutInnerRatio; // 0.0 = solid, 0.1..0.9 = ring

  // Vector Bezier path (NodeType.path)
  final List<BezierPoint> pathPoints;
  final bool pathClosed;
  final BooleanOp? booleanOp;

  // Constraints (relative to parentFrameId)
  final ConstraintH constraintH;
  final ConstraintV constraintV;

  // Frame Auto-Layout (static flexbox)
  final AutoLayoutDirection autoLayoutDirection;
  final double autoLayoutGap;
  final double autoLayoutPadTop;
  final double autoLayoutPadRight;
  final double autoLayoutPadBottom;
  final double autoLayoutPadLeft;
  final AutoLayoutAlign autoLayoutAlign;
  final AutoLayoutAlign autoLayoutCrossAlign;
  final bool autoLayoutWrap;

  // Component & Masking
  final bool isMask;
  final bool isMainComponent;
  final String? mainComponentId;

  final double opacity;
  final NodeBlendMode blendMode;
  final bool visible;
  final bool locked;
  final bool clipContent;

  // Frame layout grid
  final FrameGridType frameGridType;
  final int frameGridCount;
  final double frameGridOpacity;

  final CornerRadius cornerRadius;
  final FillStyle fill;
  final StrokeStyle stroke;
  final ShadowEffect shadow;
  final double layerBlur;
  final double backgroundBlur; // glassmorphism

  // Typography
  final String text;
  final String fontFamily;
  final double fontSize;
  final int fontWeight;
  final double lineHeight;
  final double letterSpacing;
  final NodeTextAlign textAlign;
  final TextCaseMode textCase;
  final bool underline;
  final bool strikethrough;

  // Image
  final String? imagePath;
  final ImageFitMode imageFit;
  final ImageAdjustments imageAdjustments;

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
    this.starInnerRatio = 0.45,
    this.arcStartDeg = 0.0,
    this.arcSweepDeg = 360.0,
    this.donutInnerRatio = 0.0,
    this.pathPoints = const [],
    this.pathClosed = true,
    this.booleanOp,
    this.constraintH = ConstraintH.left,
    this.constraintV = ConstraintV.top,
    this.autoLayoutDirection = AutoLayoutDirection.none,
    this.autoLayoutGap = 8.0,
    this.autoLayoutPadTop = 12.0,
    this.autoLayoutPadRight = 12.0,
    this.autoLayoutPadBottom = 12.0,
    this.autoLayoutPadLeft = 12.0,
    this.autoLayoutAlign = AutoLayoutAlign.start,
    this.autoLayoutCrossAlign = AutoLayoutAlign.start,
    this.autoLayoutWrap = false,
    this.isMask = false,
    this.isMainComponent = false,
    this.mainComponentId,
    this.opacity = 1.0,
    this.blendMode = NodeBlendMode.normal,
    this.visible = true,
    this.locked = false,
    this.clipContent = true,
    this.frameGridType = FrameGridType.none,
    this.frameGridCount = 12,
    this.frameGridOpacity = 0.10,
    this.cornerRadius = const CornerRadius(),
    this.fill = const FillStyle(),
    this.stroke = const StrokeStyle(),
    this.shadow = const ShadowEffect(),
    this.layerBlur = 0.0,
    this.backgroundBlur = 0.0,
    this.text = 'Text',
    this.fontFamily = 'Poppins',
    this.fontSize = 16.0,
    this.fontWeight = 500,
    this.lineHeight = 1.3,
    this.letterSpacing = 0.0,
    this.textAlign = NodeTextAlign.left,
    this.textCase = TextCaseMode.none,
    this.underline = false,
    this.strikethrough = false,
    this.imagePath,
    this.imageFit = ImageFitMode.cover,
    this.imageAdjustments = const ImageAdjustments(),
    this.iconName,
    this.iconSvgRaw,
  });

  Rect get rect => Rect.fromLTWH(x, y, width, height);

  String get formattedText {
    switch (textCase) {
      case TextCaseMode.none:
        return text;
      case TextCaseMode.uppercase:
        return text.toUpperCase();
      case TextCaseMode.lowercase:
        return text.toLowerCase();
      case TextCaseMode.capitalize:
        return text
            .split(' ')
            .map((w) =>
                w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' ');
    }
  }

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
    double? starInnerRatio,
    double? arcStartDeg,
    double? arcSweepDeg,
    double? donutInnerRatio,
    List<BezierPoint>? pathPoints,
    bool? pathClosed,
    Object? booleanOp = _sentinel,
    ConstraintH? constraintH,
    ConstraintV? constraintV,
    AutoLayoutDirection? autoLayoutDirection,
    double? autoLayoutGap,
    double? autoLayoutPadTop,
    double? autoLayoutPadRight,
    double? autoLayoutPadBottom,
    double? autoLayoutPadLeft,
    AutoLayoutAlign? autoLayoutAlign,
    AutoLayoutAlign? autoLayoutCrossAlign,
    bool? autoLayoutWrap,
    bool? isMask,
    bool? isMainComponent,
    Object? mainComponentId = _sentinel,
    double? opacity,
    NodeBlendMode? blendMode,
    bool? visible,
    bool? locked,
    bool? clipContent,
    FrameGridType? frameGridType,
    int? frameGridCount,
    double? frameGridOpacity,
    CornerRadius? cornerRadius,
    FillStyle? fill,
    StrokeStyle? stroke,
    ShadowEffect? shadow,
    double? layerBlur,
    double? backgroundBlur,
    String? text,
    String? fontFamily,
    double? fontSize,
    int? fontWeight,
    double? lineHeight,
    double? letterSpacing,
    NodeTextAlign? textAlign,
    TextCaseMode? textCase,
    bool? underline,
    bool? strikethrough,
    Object? imagePath = _sentinel,
    ImageFitMode? imageFit,
    ImageAdjustments? imageAdjustments,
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
      starInnerRatio: starInnerRatio ?? this.starInnerRatio,
      arcStartDeg: arcStartDeg ?? this.arcStartDeg,
      arcSweepDeg: arcSweepDeg ?? this.arcSweepDeg,
      donutInnerRatio: donutInnerRatio ?? this.donutInnerRatio,
      pathPoints: pathPoints ?? this.pathPoints,
      pathClosed: pathClosed ?? this.pathClosed,
      booleanOp: identical(booleanOp, _sentinel)
          ? this.booleanOp
          : booleanOp as BooleanOp?,
      constraintH: constraintH ?? this.constraintH,
      constraintV: constraintV ?? this.constraintV,
      autoLayoutDirection: autoLayoutDirection ?? this.autoLayoutDirection,
      autoLayoutGap: autoLayoutGap ?? this.autoLayoutGap,
      autoLayoutPadTop: autoLayoutPadTop ?? this.autoLayoutPadTop,
      autoLayoutPadRight: autoLayoutPadRight ?? this.autoLayoutPadRight,
      autoLayoutPadBottom: autoLayoutPadBottom ?? this.autoLayoutPadBottom,
      autoLayoutPadLeft: autoLayoutPadLeft ?? this.autoLayoutPadLeft,
      autoLayoutAlign: autoLayoutAlign ?? this.autoLayoutAlign,
      autoLayoutCrossAlign: autoLayoutCrossAlign ?? this.autoLayoutCrossAlign,
      autoLayoutWrap: autoLayoutWrap ?? this.autoLayoutWrap,
      isMask: isMask ?? this.isMask,
      isMainComponent: isMainComponent ?? this.isMainComponent,
      mainComponentId: identical(mainComponentId, _sentinel)
          ? this.mainComponentId
          : mainComponentId as String?,
      opacity: opacity ?? this.opacity,
      blendMode: blendMode ?? this.blendMode,
      visible: visible ?? this.visible,
      locked: locked ?? this.locked,
      clipContent: clipContent ?? this.clipContent,
      frameGridType: frameGridType ?? this.frameGridType,
      frameGridCount: frameGridCount ?? this.frameGridCount,
      frameGridOpacity: frameGridOpacity ?? this.frameGridOpacity,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      fill: fill ?? this.fill,
      stroke: stroke ?? this.stroke,
      shadow: shadow ?? this.shadow,
      layerBlur: layerBlur ?? this.layerBlur,
      backgroundBlur: backgroundBlur ?? this.backgroundBlur,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      fontWeight: fontWeight ?? this.fontWeight,
      lineHeight: lineHeight ?? this.lineHeight,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      textAlign: textAlign ?? this.textAlign,
      textCase: textCase ?? this.textCase,
      underline: underline ?? this.underline,
      strikethrough: strikethrough ?? this.strikethrough,
      imagePath:
          identical(imagePath, _sentinel) ? this.imagePath : imagePath as String?,
      imageFit: imageFit ?? this.imageFit,
      imageAdjustments: imageAdjustments ?? this.imageAdjustments,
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
        'starInnerRatio': starInnerRatio,
        'arcStartDeg': arcStartDeg,
        'arcSweepDeg': arcSweepDeg,
        'donutInnerRatio': donutInnerRatio,
        'pathPoints': pathPoints.map((p) => p.toJson()).toList(),
        'pathClosed': pathClosed,
        'booleanOp': booleanOp?.name,
        'constraintH': constraintH.name,
        'constraintV': constraintV.name,
        'autoLayoutDirection': autoLayoutDirection.name,
        'autoLayoutGap': autoLayoutGap,
        'autoLayoutPadTop': autoLayoutPadTop,
        'autoLayoutPadRight': autoLayoutPadRight,
        'autoLayoutPadBottom': autoLayoutPadBottom,
        'autoLayoutPadLeft': autoLayoutPadLeft,
        'autoLayoutAlign': autoLayoutAlign.name,
        'autoLayoutCrossAlign': autoLayoutCrossAlign.name,
        'autoLayoutWrap': autoLayoutWrap,
        'isMask': isMask,
        'isMainComponent': isMainComponent,
        'mainComponentId': mainComponentId,
        'opacity': opacity,
        'blendMode': blendMode.name,
        'visible': visible,
        'locked': locked,
        'clipContent': clipContent,
        'frameGridType': frameGridType.name,
        'frameGridCount': frameGridCount,
        'frameGridOpacity': frameGridOpacity,
        'cornerRadius': cornerRadius.toJson(),
        'fill': fill.toJson(),
        'stroke': stroke.toJson(),
        'shadow': shadow.toJson(),
        'layerBlur': layerBlur,
        'backgroundBlur': backgroundBlur,
        'text': text,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'fontWeight': fontWeight,
        'lineHeight': lineHeight,
        'letterSpacing': letterSpacing,
        'textAlign': textAlign.name,
        'textCase': textCase.name,
        'underline': underline,
        'strikethrough': strikethrough,
        'imagePath': imagePath,
        'imageFit': imageFit.name,
        'imageAdjustments': imageAdjustments.toJson(),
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
        starInnerRatio: (json['starInnerRatio'] as num?)?.toDouble() ?? 0.45,
        arcStartDeg: (json['arcStartDeg'] as num?)?.toDouble() ?? 0.0,
        arcSweepDeg: (json['arcSweepDeg'] as num?)?.toDouble() ?? 360.0,
        donutInnerRatio: (json['donutInnerRatio'] as num?)?.toDouble() ?? 0.0,
        pathPoints: (json['pathPoints'] as List<dynamic>? ?? [])
            .map((e) => BezierPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        pathClosed: json['pathClosed'] as bool? ?? true,
        booleanOp: json['booleanOp'] != null
            ? BooleanOp.values.firstWhere(
                (e) => e.name == json['booleanOp'],
                orElse: () => BooleanOp.union,
              )
            : null,
        constraintH: ConstraintH.values.firstWhere(
          (e) => e.name == json['constraintH'],
          orElse: () => ConstraintH.left,
        ),
        constraintV: ConstraintV.values.firstWhere(
          (e) => e.name == json['constraintV'],
          orElse: () => ConstraintV.top,
        ),
        autoLayoutDirection: AutoLayoutDirection.values.firstWhere(
          (e) => e.name == json['autoLayoutDirection'],
          orElse: () => AutoLayoutDirection.none,
        ),
        autoLayoutGap: (json['autoLayoutGap'] as num?)?.toDouble() ?? 8.0,
        autoLayoutPadTop:
            (json['autoLayoutPadTop'] as num?)?.toDouble() ?? 12.0,
        autoLayoutPadRight:
            (json['autoLayoutPadRight'] as num?)?.toDouble() ?? 12.0,
        autoLayoutPadBottom:
            (json['autoLayoutPadBottom'] as num?)?.toDouble() ?? 12.0,
        autoLayoutPadLeft:
            (json['autoLayoutPadLeft'] as num?)?.toDouble() ?? 12.0,
        autoLayoutAlign: AutoLayoutAlign.values.firstWhere(
          (e) => e.name == json['autoLayoutAlign'],
          orElse: () => AutoLayoutAlign.start,
        ),
        autoLayoutCrossAlign: AutoLayoutAlign.values.firstWhere(
          (e) => e.name == json['autoLayoutCrossAlign'],
          orElse: () => AutoLayoutAlign.start,
        ),
        autoLayoutWrap: json['autoLayoutWrap'] as bool? ?? false,
        isMask: json['isMask'] as bool? ?? false,
        isMainComponent: json['isMainComponent'] as bool? ?? false,
        mainComponentId: json['mainComponentId'] as String?,
        opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
        blendMode: NodeBlendMode.values.firstWhere(
          (e) => e.name == json['blendMode'],
          orElse: () => NodeBlendMode.normal,
        ),
        visible: json['visible'] as bool? ?? true,
        locked: json['locked'] as bool? ?? false,
        clipContent: json['clipContent'] as bool? ?? true,
        frameGridType: FrameGridType.values.firstWhere(
          (e) => e.name == json['frameGridType'],
          orElse: () => FrameGridType.none,
        ),
        frameGridCount: (json['frameGridCount'] as num?)?.toInt() ?? 12,
        frameGridOpacity: (json['frameGridOpacity'] as num?)?.toDouble() ?? 0.10,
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
        backgroundBlur: (json['backgroundBlur'] as num?)?.toDouble() ?? 0.0,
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
        textCase: TextCaseMode.values.firstWhere(
          (e) => e.name == json['textCase'],
          orElse: () => TextCaseMode.none,
        ),
        underline: json['underline'] as bool? ?? false,
        strikethrough: json['strikethrough'] as bool? ?? false,
        imagePath: json['imagePath'] as String?,
        imageFit: ImageFitMode.values.firstWhere(
          (e) => e.name == json['imageFit'],
          orElse: () => ImageFitMode.cover,
        ),
        imageAdjustments: json['imageAdjustments'] != null
            ? ImageAdjustments.fromJson(
                json['imageAdjustments'] as Map<String, dynamic>)
            : const ImageAdjustments(),
        iconName: json['iconName'] as String?,
        iconSvgRaw: json['iconSvgRaw'] as String?,
      );
}

const Object _sentinel = Object();
