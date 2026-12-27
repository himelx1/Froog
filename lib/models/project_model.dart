import 'design_node.dart';

class CanvasGuide {
  final String id;
  final bool isHorizontal;
  final double position;

  const CanvasGuide({
    required this.id,
    required this.isHorizontal,
    required this.position,
  });

  CanvasGuide copyWith({
    String? id,
    bool? isHorizontal,
    double? position,
  }) {
    return CanvasGuide(
      id: id ?? this.id,
      isHorizontal: isHorizontal ?? this.isHorizontal,
      position: position ?? this.position,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'isHorizontal': isHorizontal,
        'position': position,
      };

  factory CanvasGuide.fromJson(Map<String, dynamic> json) => CanvasGuide(
        id: json['id'] as String,
        isHorizontal: json['isHorizontal'] as bool? ?? true,
        position: (json['position'] as num?)?.toDouble() ?? 0.0,
      );
}

class TextStyleToken {
  final String id;
  final String name;
  final String fontFamily;
  final double fontSize;
  final int fontWeight;
  final double lineHeight;
  final double letterSpacing;

  const TextStyleToken({
    required this.id,
    required this.name,
    this.fontFamily = 'Poppins',
    this.fontSize = 16.0,
    this.fontWeight = 500,
    this.lineHeight = 1.3,
    this.letterSpacing = 0.0,
  });

  TextStyleToken copyWith({
    String? id,
    String? name,
    String? fontFamily,
    double? fontSize,
    int? fontWeight,
    double? lineHeight,
    double? letterSpacing,
  }) {
    return TextStyleToken(
      id: id ?? this.id,
      name: name ?? this.name,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      fontWeight: fontWeight ?? this.fontWeight,
      lineHeight: lineHeight ?? this.lineHeight,
      letterSpacing: letterSpacing ?? this.letterSpacing,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'fontWeight': fontWeight,
        'lineHeight': lineHeight,
        'letterSpacing': letterSpacing,
      };

  factory TextStyleToken.fromJson(Map<String, dynamic> json) => TextStyleToken(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Style',
        fontFamily: json['fontFamily'] as String? ?? 'Poppins',
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? 16.0,
        fontWeight: (json['fontWeight'] as num?)?.toInt() ?? 500,
        lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.3,
        letterSpacing: (json['letterSpacing'] as num?)?.toDouble() ?? 0.0,
      );
}

class DesignPage {
  final String id;
  final String name;
  final int backgroundColor;
  final List<DesignNode> nodes;
  final List<CanvasGuide> guides;

  const DesignPage({
    required this.id,
    required this.name,
    this.backgroundColor = 0xFF1E1E1E,
    this.nodes = const [],
    this.guides = const [],
  });

  DesignPage copyWith({
    String? id,
    String? name,
    int? backgroundColor,
    List<DesignNode>? nodes,
    List<CanvasGuide>? guides,
  }) {
    return DesignPage(
      id: id ?? this.id,
      name: name ?? this.name,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      nodes: nodes ?? this.nodes,
      guides: guides ?? this.guides,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'backgroundColor': backgroundColor,
        'nodes': nodes.map((n) => n.toJson()).toList(),
        'guides': guides.map((g) => g.toJson()).toList(),
      };

  factory DesignPage.fromJson(Map<String, dynamic> json) => DesignPage(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Page 1',
        backgroundColor: (json['backgroundColor'] as num?)?.toInt() ?? 0xFF1E1E1E,
        nodes: (json['nodes'] as List<dynamic>? ?? [])
            .map((e) => DesignNode.fromJson(e as Map<String, dynamic>))
            .toList(),
        guides: (json['guides'] as List<dynamic>? ?? [])
            .map((e) => CanvasGuide.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class FroogProject {
  static const int currentSchemaVersion = 4;

  final int schemaVersion;
  final String id;
  final String name;
  final DateTime updatedAt;
  final List<DesignPage> pages;
  final List<int> colorTokens; // Saved reusable brand colors across screens
  final List<TextStyleToken> textStyles; // Saved reusable typography tokens

  const FroogProject({
    this.schemaVersion = currentSchemaVersion,
    required this.id,
    required this.name,
    required this.updatedAt,
    required this.pages,
    this.colorTokens = const [0xFF0D99FF, 0xFF14AE5C, 0xFFFFCD29, 0xFFF24822],
    this.textStyles = const [
      TextStyleToken(
        id: 'ts_h1',
        name: 'Heading',
        fontFamily: 'Poppins',
        fontSize: 28,
        fontWeight: 700,
        lineHeight: 1.2,
      ),
      TextStyleToken(
        id: 'ts_body',
        name: 'Body',
        fontFamily: 'Poppins',
        fontSize: 15,
        fontWeight: 400,
        lineHeight: 1.45,
      ),
      TextStyleToken(
        id: 'ts_caption',
        name: 'Caption',
        fontFamily: 'Poppins',
        fontSize: 12,
        fontWeight: 500,
        lineHeight: 1.3,
        letterSpacing: 0.3,
      ),
    ],
  });

  FroogProject copyWith({
    int? schemaVersion,
    String? id,
    String? name,
    DateTime? updatedAt,
    List<DesignPage>? pages,
    List<int>? colorTokens,
    List<TextStyleToken>? textStyles,
  }) {
    return FroogProject(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      id: id ?? this.id,
      name: name ?? this.name,
      updatedAt: updatedAt ?? this.updatedAt,
      pages: pages ?? this.pages,
      colorTokens: colorTokens ?? this.colorTokens,
      textStyles: textStyles ?? this.textStyles,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'id': id,
        'name': name,
        'updatedAt': updatedAt.toIso8601String(),
        'pages': pages.map((p) => p.toJson()).toList(),
        'colorTokens': colorTokens,
        'textStyles': textStyles.map((t) => t.toJson()).toList(),
      };

  factory FroogProject.fromJson(Map<String, dynamic> json) => FroogProject(
        schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 3,
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Untitled',
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
        pages: (json['pages'] as List<dynamic>? ?? [])
            .map((e) => DesignPage.fromJson(e as Map<String, dynamic>))
            .toList(),
        colorTokens: (json['colorTokens'] as List<dynamic>?)
                ?.map((e) => (e as num).toInt())
                .toList() ??
            const [0xFF0D99FF, 0xFF14AE5C, 0xFFFFCD29, 0xFFF24822],
        textStyles: (json['textStyles'] as List<dynamic>?)
                ?.map((e) =>
                    TextStyleToken.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [
              TextStyleToken(
                id: 'ts_h1',
                name: 'Heading',
                fontFamily: 'Poppins',
                fontSize: 28,
                fontWeight: 700,
                lineHeight: 1.2,
              ),
              TextStyleToken(
                id: 'ts_body',
                name: 'Body',
                fontFamily: 'Poppins',
                fontSize: 15,
                fontWeight: 400,
                lineHeight: 1.45,
              ),
              TextStyleToken(
                id: 'ts_caption',
                name: 'Caption',
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: 500,
                lineHeight: 1.3,
                letterSpacing: 0.3,
              ),
            ],
      );
}
