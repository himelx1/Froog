enum BarLocation {
  top,
  bottom,
}

class ToolbarSettings {
  final BarLocation undoRedoBar;
  final BarLocation creationToolsBar;
  final BarLocation layersInspectBar;
  final BarLocation zoomBar;
  final bool showGrid;
  final bool snapToGrid;
  final double gridSize;
  final bool showSafeArea;

  const ToolbarSettings({
    this.undoRedoBar = BarLocation.top,
    this.creationToolsBar = BarLocation.bottom,
    this.layersInspectBar = BarLocation.bottom,
    this.zoomBar = BarLocation.top,
    this.showGrid = true,
    this.snapToGrid = true,
    this.gridSize = 8.0,
    this.showSafeArea = true,
  });

  ToolbarSettings copyWith({
    BarLocation? undoRedoBar,
    BarLocation? creationToolsBar,
    BarLocation? layersInspectBar,
    BarLocation? zoomBar,
    bool? showGrid,
    bool? snapToGrid,
    double? gridSize,
    bool? showSafeArea,
  }) {
    return ToolbarSettings(
      undoRedoBar: undoRedoBar ?? this.undoRedoBar,
      creationToolsBar: creationToolsBar ?? this.creationToolsBar,
      layersInspectBar: layersInspectBar ?? this.layersInspectBar,
      zoomBar: zoomBar ?? this.zoomBar,
      showGrid: showGrid ?? this.showGrid,
      snapToGrid: snapToGrid ?? this.snapToGrid,
      gridSize: gridSize ?? this.gridSize,
      showSafeArea: showSafeArea ?? this.showSafeArea,
    );
  }

  Map<String, dynamic> toJson() => {
        'undoRedoBar': undoRedoBar.name,
        'creationToolsBar': creationToolsBar.name,
        'layersInspectBar': layersInspectBar.name,
        'zoomBar': zoomBar.name,
        'showGrid': showGrid,
        'snapToGrid': snapToGrid,
        'gridSize': gridSize,
        'showSafeArea': showSafeArea,
      };

  factory ToolbarSettings.fromJson(Map<String, dynamic> json) => ToolbarSettings(
        undoRedoBar: BarLocation.values.firstWhere(
          (e) => e.name == json['undoRedoBar'],
          orElse: () => BarLocation.top,
        ),
        creationToolsBar: BarLocation.values.firstWhere(
          (e) => e.name == json['creationToolsBar'],
          orElse: () => BarLocation.bottom,
        ),
        layersInspectBar: BarLocation.values.firstWhere(
          (e) => e.name == json['layersInspectBar'],
          orElse: () => BarLocation.bottom,
        ),
        zoomBar: BarLocation.values.firstWhere(
          (e) => e.name == json['zoomBar'],
          orElse: () => BarLocation.top,
        ),
        showGrid: json['showGrid'] as bool? ?? true,
        snapToGrid: json['snapToGrid'] as bool? ?? true,
        gridSize: (json['gridSize'] as num?)?.toDouble() ?? 8.0,
        showSafeArea: json['showSafeArea'] as bool? ?? true,
      );
}
