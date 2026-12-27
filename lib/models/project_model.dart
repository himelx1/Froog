import 'design_node.dart';

class DesignPage {
  final String id;
  final String name;
  final int backgroundColor;
  final List<DesignNode> nodes;

  const DesignPage({
    required this.id,
    required this.name,
    this.backgroundColor = 0xFF1E1E1E,
    this.nodes = const [],
  });

  DesignPage copyWith({
    String? id,
    String? name,
    int? backgroundColor,
    List<DesignNode>? nodes,
  }) {
    return DesignPage(
      id: id ?? this.id,
      name: name ?? this.name,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      nodes: nodes ?? this.nodes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'backgroundColor': backgroundColor,
        'nodes': nodes.map((n) => n.toJson()).toList(),
      };

  factory DesignPage.fromJson(Map<String, dynamic> json) => DesignPage(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Page 1',
        backgroundColor: (json['backgroundColor'] as num?)?.toInt() ?? 0xFF1E1E1E,
        nodes: (json['nodes'] as List<dynamic>? ?? [])
            .map((e) => DesignNode.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class FroogProject {
  final String id;
  final String name;
  final DateTime updatedAt;
  final List<DesignPage> pages;
  final List<int> colorTokens; // Saved reusable brand colors across screens

  const FroogProject({
    required this.id,
    required this.name,
    required this.updatedAt,
    required this.pages,
    this.colorTokens = const [0xFF0D99FF, 0xFF14AE5C, 0xFFFFCD29, 0xFFF24822],
  });

  FroogProject copyWith({
    String? id,
    String? name,
    DateTime? updatedAt,
    List<DesignPage>? pages,
    List<int>? colorTokens,
  }) {
    return FroogProject(
      id: id ?? this.id,
      name: name ?? this.name,
      updatedAt: updatedAt ?? this.updatedAt,
      pages: pages ?? this.pages,
      colorTokens: colorTokens ?? this.colorTokens,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'updatedAt': updatedAt.toIso8601String(),
        'pages': pages.map((p) => p.toJson()).toList(),
        'colorTokens': colorTokens,
      };

  factory FroogProject.fromJson(Map<String, dynamic> json) => FroogProject(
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
      );
}
