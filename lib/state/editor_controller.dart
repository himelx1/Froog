import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:uuid/uuid.dart';
import '../models/design_node.dart';
import '../models/device_preset.dart';
import '../models/project_model.dart';
import '../services/project_storage_service.dart';

enum ActiveTool {
  select,
  frame,
  rectangle,
  ellipse,
  line,
  text,
}

enum OpenPanel {
  none,
  layers,
  inspector,
  assets,
}

enum AlignmentAction {
  left,
  centerH,
  right,
  top,
  centerV,
  bottom,
}

class EditorController extends ChangeNotifier {
  static const _uuid = Uuid();
  static const int _maxHistory = 40;

  FroogProject? _project;
  int _activePageIndex = 0;
  String? _selectedNodeId;
  ActiveTool _activeTool = ActiveTool.select;
  OpenPanel _openPanel = OpenPanel.none;

  // Camera transform
  Offset _pan = Offset.zero;
  double _zoom = 1.0;

  // Snap guides rendered during active drag
  double? snapGuideX;
  double? snapGuideY;

  // Undo/Redo snapshots of active page nodes
  final List<List<DesignNode>> _undoStack = [];
  final List<List<DesignNode>> _redoStack = [];

  // Runtime caches for fast CustomPainter rendering
  final Map<String, ui.Image> imageCache = {};
  final Map<String, PictureInfo> svgCache = {};

  FroogProject? get project => _project;
  int get activePageIndex => _activePageIndex;
  ActiveTool get activeTool => _activeTool;
  OpenPanel get openPanel => _openPanel;
  Offset get pan => _pan;
  double get zoom => _zoom;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  DesignPage? get activePage {
    final p = _project;
    if (p == null || p.pages.isEmpty) return null;
    final idx = _activePageIndex.clamp(0, p.pages.length - 1);
    return p.pages[idx];
  }

  List<DesignNode> get nodes => activePage?.nodes ?? const [];

  DesignNode? get selectedNode {
    if (_selectedNodeId == null) return null;
    try {
      return nodes.firstWhere((n) => n.id == _selectedNodeId);
    } catch (_) {
      return null;
    }
  }

  DesignNode? get selectedOrFirstFrame {
    final sel = selectedNode;
    if (sel != null && sel.type == NodeType.frame) return sel;
    if (sel?.parentFrameId != null) {
      try {
        return nodes.firstWhere((n) => n.id == sel!.parentFrameId);
      } catch (_) {}
    }
    try {
      return nodes.firstWhere((n) => n.type == NodeType.frame);
    } catch (_) {
      return null;
    }
  }

  void setTool(ActiveTool tool) {
    _activeTool = tool;
    notifyListeners();
  }

  void togglePanel(OpenPanel panel) {
    _openPanel = _openPanel == panel ? OpenPanel.none : panel;
    notifyListeners();
  }

  void closePanel() {
    if (_openPanel != OpenPanel.none) {
      _openPanel = OpenPanel.none;
      notifyListeners();
    }
  }

  void selectNode(String? id) {
    if (_selectedNodeId != id) {
      _selectedNodeId = id;
      notifyListeners();
    }
  }

  // ---- Project & Pages ----

  Future<FroogProject> createNewProject(String name) async {
    final defaultFrameId = _uuid.v4();
    final headerId = _uuid.v4();
    final titleId = _uuid.v4();
    final cardId = _uuid.v4();
    final btnId = _uuid.v4();
    final btnLabelId = _uuid.v4();

    final starterNodes = <DesignNode>[
      DesignNode(
        id: defaultFrameId,
        name: 'iPhone 15 / 16',
        type: NodeType.frame,
        x: 0,
        y: 0,
        width: 393,
        height: 852,
        cornerRadius: const CornerRadius.all(40),
        fill: const FillStyle(color: 0xFF141416),
        stroke: const StrokeStyle(color: 0xFF3A3A3D, width: 1, enabled: true),
        clipContent: true,
      ),
      DesignNode(
        id: headerId,
        name: 'Header Bar',
        type: NodeType.rectangle,
        parentFrameId: defaultFrameId,
        x: 20,
        y: 56,
        width: 353,
        height: 48,
        cornerRadius: const CornerRadius.all(10),
        fill: const FillStyle(color: 0xFF232327),
      ),
      DesignNode(
        id: titleId,
        name: 'Screen Title',
        type: NodeType.text,
        parentFrameId: defaultFrameId,
        x: 36,
        y: 68,
        width: 240,
        height: 28,
        text: 'Welcome to Froog',
        fontFamily: 'Poppins',
        fontSize: 18,
        fontWeight: 600,
        fill: const FillStyle(color: 0xFFFFFFFF),
      ),
      DesignNode(
        id: cardId,
        name: 'Hero Card',
        type: NodeType.rectangle,
        parentFrameId: defaultFrameId,
        x: 20,
        y: 124,
        width: 353,
        height: 180,
        cornerRadius: const CornerRadius.all(16),
        fill: const FillStyle(
          type: FillType.linearGradient,
          color: 0xFF0D99FF,
          gradientEndColor: 0xFF1E3A8A,
          gradientAngleDeg: 135,
        ),
        shadow: const ShadowEffect(
          enabled: true,
          color: 0x550D99FF,
          offsetY: 10,
          blur: 24,
        ),
      ),
      DesignNode(
        id: btnId,
        name: 'Primary Button',
        type: NodeType.rectangle,
        parentFrameId: defaultFrameId,
        x: 20,
        y: 332,
        width: 353,
        height: 48,
        cornerRadius: const CornerRadius.all(10),
        fill: const FillStyle(color: 0xFF0D99FF),
      ),
      DesignNode(
        id: btnLabelId,
        name: 'Button Label',
        type: NodeType.text,
        parentFrameId: defaultFrameId,
        x: 136,
        y: 345,
        width: 120,
        height: 24,
        text: 'Get Started',
        fontFamily: 'Poppins',
        fontSize: 14,
        fontWeight: 600,
        textAlign: NodeTextAlign.center,
        fill: const FillStyle(color: 0xFFFFFFFF),
      ),
    ];

    final project = FroogProject(
      id: _uuid.v4(),
      name: name.trim().isEmpty ? 'Untitled Screen' : name.trim(),
      updatedAt: DateTime.now(),
      pages: [
        DesignPage(
          id: _uuid.v4(),
          name: 'Screen 1',
          nodes: starterNodes,
        ),
      ],
    );
    await ProjectStorageService.saveProject(project);
    openProject(project);
    return project;
  }

  void openProject(FroogProject project) {
    _project = project;
    _activePageIndex = 0;
    _selectedNodeId = project.pages.isNotEmpty && project.pages.first.nodes.isNotEmpty
        ? project.pages.first.nodes.first.id
        : null;
    _undoStack.clear();
    _redoStack.clear();
    _activeTool = ActiveTool.select;
    _openPanel = OpenPanel.none;
    _preloadMediaCaches();
    notifyListeners();
  }

  Future<void> saveProject() async {
    final p = _project;
    if (p == null) return;
    final updated = p.copyWith(updatedAt: DateTime.now());
    _project = updated;
    await ProjectStorageService.saveProject(updated);
  }

  void renameProject(String newName) {
    final p = _project;
    if (p == null || newName.trim().isEmpty) return;
    _project = p.copyWith(name: newName.trim(), updatedAt: DateTime.now());
    saveProject();
    notifyListeners();
  }

  void addPage() {
    final p = _project;
    if (p == null) return;
    final newPage = DesignPage(
      id: _uuid.v4(),
      name: 'Screen ${p.pages.length + 1}',
      nodes: const [],
    );
    _project = p.copyWith(pages: [...p.pages, newPage]);
    _activePageIndex = p.pages.length;
    _selectedNodeId = null;
    _undoStack.clear();
    _redoStack.clear();
    saveProject();
    notifyListeners();
  }

  void switchPage(int index) {
    final p = _project;
    if (p == null || index < 0 || index >= p.pages.length) return;
    _activePageIndex = index;
    _selectedNodeId = null;
    _undoStack.clear();
    _redoStack.clear();
    notifyListeners();
  }

  void updatePageBackground(int argb) {
    final page = activePage;
    final p = _project;
    if (page == null || p == null) return;
    final pages = [...p.pages];
    pages[_activePageIndex] = page.copyWith(backgroundColor: argb);
    _project = p.copyWith(pages: pages);
    saveProject();
    notifyListeners();
  }

  // ---- History ----

  void pushUndoSnapshot() {
    final current = List<DesignNode>.from(nodes);
    _undoStack.add(current);
    if (_undoStack.length > _maxHistory) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  void undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(List<DesignNode>.from(nodes));
    final prev = _undoStack.removeLast();
    _replaceNodes(prev);
    saveProject();
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(List<DesignNode>.from(nodes));
    final next = _redoStack.removeLast();
    _replaceNodes(next);
    saveProject();
    notifyListeners();
  }

  void _replaceNodes(List<DesignNode> newNodes) {
    final p = _project;
    final page = activePage;
    if (p == null || page == null) return;
    final pages = [...p.pages];
    pages[_activePageIndex] = page.copyWith(nodes: newNodes);
    _project = p.copyWith(pages: pages);
    if (_selectedNodeId != null && !newNodes.any((n) => n.id == _selectedNodeId)) {
      _selectedNodeId = null;
    }
  }

  // ---- Camera ----

  void setCamera(Offset pan, double zoom) {
    _pan = pan;
    _zoom = zoom.clamp(0.1, 8.0);
    notifyListeners();
  }

  void zoomBy(double factor, Offset viewportCenter) {
    final prevZoom = _zoom;
    final nextZoom = (prevZoom * factor).clamp(0.1, 8.0);
    final canvasPt = (viewportCenter - _pan) / prevZoom;
    _zoom = nextZoom;
    _pan = viewportCenter - canvasPt * nextZoom;
    notifyListeners();
  }

  void fitToViewport(Size viewport) {
    final frame = selectedOrFirstFrame;
    if (frame == null) {
      _zoom = 1.0;
      _pan = Offset(viewport.width / 2, viewport.height / 2);
      notifyListeners();
      return;
    }
    final padX = 40.0;
    final padY = 64.0;
    final zx = (viewport.width - padX) / math.max(1, frame.width);
    final zy = (viewport.height - padY) / math.max(1, frame.height);
    _zoom = math.min(zx, zy).clamp(0.15, 2.0);
    final centerCanvas = Offset(frame.x + frame.width / 2, frame.y + frame.height / 2);
    _pan = Offset(viewport.width / 2, viewport.height / 2) - centerCanvas * _zoom;
    notifyListeners();
  }

  Offset screenToCanvas(Offset screenPt) => (screenPt - _pan) / _zoom;
  Offset canvasToScreen(Offset canvasPt) => canvasPt * _zoom + _pan;

  // ---- Node CRUD ----

  void addFrameFromPreset(DevicePreset preset) {
    pushUndoSnapshot();
    final existingFrames = nodes.where((n) => n.type == NodeType.frame).length;
    final xOffset = existingFrames * (preset.width + 60);
    final frame = DesignNode(
      id: _uuid.v4(),
      name: preset.name,
      type: NodeType.frame,
      x: xOffset,
      y: 0,
      width: preset.width,
      height: preset.height,
      cornerRadius: CornerRadius.all(preset.cornerRadius),
      fill: const FillStyle(color: 0xFF1A1A1D),
      stroke: const StrokeStyle(color: 0xFF3E3E42, width: 1, enabled: true),
      clipContent: true,
    );
    _replaceNodes([...nodes, frame]);
    _selectedNodeId = frame.id;
    _activeTool = ActiveTool.select;
    saveProject();
    notifyListeners();
  }

  void addCustomFrame(String name, double width, double height, double radius) {
    addFrameFromPreset(
      DevicePreset(
        brand: 'Custom',
        name: name.trim().isEmpty ? 'Custom Frame' : name.trim(),
        width: width.clamp(80, 2400),
        height: height.clamp(80, 3200),
        cornerRadius: radius.clamp(0, 120),
      ),
    );
  }

  void addNodeAtCenter(NodeType type, {String? customName}) {
    pushUndoSnapshot();
    final parent = selectedOrFirstFrame;
    final cx = parent != null ? parent.x + parent.width / 2 : 120.0;
    final cy = parent != null ? parent.y + parent.height / 2 : 200.0;

    final DesignNode node;
    switch (type) {
      case NodeType.frame:
        addFrameFromPreset(DevicePresets.all[4]); // iPhone 15/16
        return;
      case NodeType.rectangle:
        node = DesignNode(
          id: _uuid.v4(),
          name: customName ?? 'Rectangle',
          type: NodeType.rectangle,
          parentFrameId: parent?.id,
          x: cx - 75,
          y: cy - 45,
          width: 150,
          height: 90,
          cornerRadius: const CornerRadius.all(8),
          fill: const FillStyle(color: 0xFF0D99FF),
        );
        break;
      case NodeType.ellipse:
        node = DesignNode(
          id: _uuid.v4(),
          name: customName ?? 'Ellipse',
          type: NodeType.ellipse,
          parentFrameId: parent?.id,
          x: cx - 45,
          y: cy - 45,
          width: 90,
          height: 90,
          fill: const FillStyle(color: 0xFF6366F1),
        );
        break;
      case NodeType.line:
        node = DesignNode(
          id: _uuid.v4(),
          name: customName ?? 'Divider',
          type: NodeType.line,
          parentFrameId: parent?.id,
          x: cx - 80,
          y: cy,
          width: 160,
          height: 2,
          fill: const FillStyle(color: 0xFF666666),
          stroke: const StrokeStyle(color: 0xFF666666, width: 2, enabled: true),
        );
        break;
      case NodeType.text:
        node = DesignNode(
          id: _uuid.v4(),
          name: customName ?? 'Text',
          type: NodeType.text,
          parentFrameId: parent?.id,
          x: cx - 70,
          y: cy - 16,
          width: 140,
          height: 32,
          text: 'Heading Text',
          fontFamily: 'Poppins',
          fontSize: 18,
          fontWeight: 600,
          fill: const FillStyle(color: 0xFFFFFFFF),
        );
        break;
      case NodeType.image:
      case NodeType.icon:
        return;
    }

    _replaceNodes([...nodes, node]);
    _selectedNodeId = node.id;
    _activeTool = ActiveTool.select;
    saveProject();
    notifyListeners();
  }

  Future<void> addImageNode(String filePath) async {
    pushUndoSnapshot();
    final parent = selectedOrFirstFrame;
    final cx = parent != null ? parent.x + parent.width / 2 : 120.0;
    final cy = parent != null ? parent.y + parent.height / 2 : 200.0;
    final node = DesignNode(
      id: _uuid.v4(),
      name: 'Image',
      type: NodeType.image,
      parentFrameId: parent?.id,
      x: cx - 90,
      y: cy - 70,
      width: 180,
      height: 140,
      cornerRadius: const CornerRadius.all(8),
      imagePath: filePath,
      fill: const FillStyle(enabled: false),
    );
    await _loadImageToCache(filePath);
    _replaceNodes([...nodes, node]);
    _selectedNodeId = node.id;
    saveProject();
    notifyListeners();
  }

  Future<void> addIconNode(String iconName, String svgRaw) async {
    pushUndoSnapshot();
    final parent = selectedOrFirstFrame;
    final cx = parent != null ? parent.x + parent.width / 2 : 120.0;
    final cy = parent != null ? parent.y + parent.height / 2 : 200.0;
    final node = DesignNode(
      id: _uuid.v4(),
      name: iconName.split(':').last,
      type: NodeType.icon,
      parentFrameId: parent?.id,
      x: cx - 24,
      y: cy - 24,
      width: 48,
      height: 48,
      iconName: iconName,
      iconSvgRaw: svgRaw,
      fill: const FillStyle(color: 0xFFFFFFFF),
    );
    await _loadSvgToCache(node.id, svgRaw);
    _replaceNodes([...nodes, node]);
    _selectedNodeId = node.id;
    saveProject();
    notifyListeners();
  }

  void addWireframeSection(String sectionType) {
    final parent = selectedOrFirstFrame;
    if (parent == null) {
      addFrameFromPreset(DevicePresets.all[4]);
    }
    final frame = selectedOrFirstFrame!;
    pushUndoSnapshot();
    final added = <DesignNode>[];

    switch (sectionType) {
      case 'appbar':
        added.add(DesignNode(
          id: _uuid.v4(),
          name: 'AppBar Surface',
          type: NodeType.rectangle,
          parentFrameId: frame.id,
          x: frame.x,
          y: frame.y + 44,
          width: frame.width,
          height: 52,
          fill: const FillStyle(color: 0xFF232327),
          stroke: const StrokeStyle(color: 0xFF333338, width: 1, enabled: true),
        ));
        added.add(DesignNode(
          id: _uuid.v4(),
          name: 'AppBar Title',
          type: NodeType.text,
          parentFrameId: frame.id,
          x: frame.x + 20,
          y: frame.y + 58,
          width: 200,
          height: 26,
          text: 'Page Title',
          fontSize: 16,
          fontWeight: 600,
          fill: const FillStyle(color: 0xFFFFFFFF),
        ));
        break;
      case 'bottomnav':
        added.add(DesignNode(
          id: _uuid.v4(),
          name: 'Bottom Nav Bar',
          type: NodeType.rectangle,
          parentFrameId: frame.id,
          x: frame.x,
          y: frame.y + frame.height - 64,
          width: frame.width,
          height: 64,
          fill: const FillStyle(color: 0xFF232327),
          stroke: const StrokeStyle(color: 0xFF333338, width: 1, enabled: true),
        ));
        break;
      case 'card':
        added.add(DesignNode(
          id: _uuid.v4(),
          name: 'UI Card',
          type: NodeType.rectangle,
          parentFrameId: frame.id,
          x: frame.x + 20,
          y: frame.y + 180,
          width: frame.width - 40,
          height: 140,
          cornerRadius: const CornerRadius.all(12),
          fill: const FillStyle(color: 0xFF26262B),
          stroke: const StrokeStyle(color: 0xFF3B3B42, width: 1, enabled: true),
          shadow: const ShadowEffect(enabled: true, blur: 16, offsetY: 6),
        ));
        break;
      case 'button':
        added.add(DesignNode(
          id: _uuid.v4(),
          name: 'CTA Button',
          type: NodeType.rectangle,
          parentFrameId: frame.id,
          x: frame.x + 20,
          y: frame.y + 360,
          width: frame.width - 40,
          height: 46,
          cornerRadius: const CornerRadius.all(8),
          fill: const FillStyle(color: 0xFF0D99FF),
        ));
        added.add(DesignNode(
          id: _uuid.v4(),
          name: 'CTA Text',
          type: NodeType.text,
          parentFrameId: frame.id,
          x: frame.x + frame.width / 2 - 50,
          y: frame.y + 372,
          width: 100,
          height: 24,
          text: 'Continue',
          fontSize: 14,
          fontWeight: 600,
          textAlign: NodeTextAlign.center,
          fill: const FillStyle(color: 0xFFFFFFFF),
        ));
        break;
      case 'input':
        added.add(DesignNode(
          id: _uuid.v4(),
          name: 'Text Field',
          type: NodeType.rectangle,
          parentFrameId: frame.id,
          x: frame.x + 20,
          y: frame.y + 420,
          width: frame.width - 40,
          height: 44,
          cornerRadius: const CornerRadius.all(8),
          fill: const FillStyle(color: 0xFF1F1F23),
          stroke: const StrokeStyle(color: 0xFF44444B, width: 1, enabled: true),
        ));
        added.add(DesignNode(
          id: _uuid.v4(),
          name: 'Placeholder',
          type: NodeType.text,
          parentFrameId: frame.id,
          x: frame.x + 34,
          y: frame.y + 432,
          width: 180,
          height: 22,
          text: 'Enter your email...',
          fontSize: 13,
          fontWeight: 400,
          fill: const FillStyle(color: 0xFF888891),
        ));
        break;
    }

    if (added.isNotEmpty) {
      _replaceNodes([...nodes, ...added]);
      _selectedNodeId = added.first.id;
      saveProject();
      notifyListeners();
    }
  }

  void updateNode(DesignNode updated, {bool recordUndo = false, bool persist = false}) {
    if (recordUndo) pushUndoSnapshot();
    final next = nodes.map((n) => n.id == updated.id ? updated : n).toList();
    _replaceNodes(next);
    if (persist) saveProject();
    notifyListeners();
  }

  void duplicateSelected() {
    final sel = selectedNode;
    if (sel == null) return;
    pushUndoSnapshot();
    final dup = sel.copyWith(
      id: _uuid.v4(),
      name: '${sel.name} Copy',
      x: sel.x + 20,
      y: sel.y + 20,
    );
    _replaceNodes([...nodes, dup]);
    _selectedNodeId = dup.id;
    if (dup.iconSvgRaw != null && dup.iconSvgRaw!.isNotEmpty) {
      _loadSvgToCache(dup.id, dup.iconSvgRaw!);
    }
    saveProject();
    notifyListeners();
  }

  void deleteSelected() {
    final sel = selectedNode;
    if (sel == null) return;
    pushUndoSnapshot();
    final next = nodes
        .where((n) => n.id != sel.id && n.parentFrameId != sel.id)
        .toList();
    _replaceNodes(next);
    _selectedNodeId = null;
    saveProject();
    notifyListeners();
  }

  void reorderLayers(int oldIndexDisplay, int newIndexDisplay) {
    // Layers sheet shows top-most (highest z-index) at index 0.
    pushUndoSnapshot();
    final list = List<DesignNode>.from(nodes.reversed);
    if (newIndexDisplay > oldIndexDisplay) newIndexDisplay -= 1;
    final moved = list.removeAt(oldIndexDisplay);
    list.insert(newIndexDisplay, moved);
    _replaceNodes(list.reversed.toList());
    saveProject();
    notifyListeners();
  }

  void alignSelected(AlignmentAction action) {
    final sel = selectedNode;
    if (sel == null || sel.locked) return;
    DesignNode? parent;
    if (sel.parentFrameId != null) {
      try {
        parent = nodes.firstWhere((n) => n.id == sel.parentFrameId);
      } catch (_) {}
    }
    if (parent == null) return;
    pushUndoSnapshot();
    double nx = sel.x;
    double ny = sel.y;
    switch (action) {
      case AlignmentAction.left:
        nx = parent.x;
        break;
      case AlignmentAction.centerH:
        nx = parent.x + (parent.width - sel.width) / 2;
        break;
      case AlignmentAction.right:
        nx = parent.x + parent.width - sel.width;
        break;
      case AlignmentAction.top:
        ny = parent.y;
        break;
      case AlignmentAction.centerV:
        ny = parent.y + (parent.height - sel.height) / 2;
        break;
      case AlignmentAction.bottom:
        ny = parent.y + parent.height - sel.height;
        break;
    }
    updateNode(sel.copyWith(x: nx, y: ny), persist: true);
  }

  void applyDevicePresetToSelectedFrame(DevicePreset preset) {
    final sel = selectedNode;
    if (sel == null || sel.type != NodeType.frame) return;
    updateNode(
      sel.copyWith(
        name: preset.name,
        width: preset.width,
        height: preset.height,
        cornerRadius: CornerRadius.all(preset.cornerRadius),
      ),
      recordUndo: true,
      persist: true,
    );
  }

  void moveFrameWithChildren(String frameId, double dx, double dy) {
    final next = nodes.map((n) {
      if (n.id == frameId || n.parentFrameId == frameId) {
        return n.copyWith(x: n.x + dx, y: n.y + dy);
      }
      return n;
    }).toList();
    _replaceNodes(next);
    notifyListeners();
  }

  Future<void> _preloadMediaCaches() async {
    for (final n in nodes) {
      if (n.type == NodeType.image && n.imagePath != null) {
        await _loadImageToCache(n.imagePath!);
      } else if (n.type == NodeType.icon &&
          n.iconSvgRaw != null &&
          n.iconSvgRaw!.isNotEmpty) {
        await _loadSvgToCache(n.id, n.iconSvgRaw!);
      }
    }
    notifyListeners();
  }

  Future<void> _loadImageToCache(String path) async {
    if (imageCache.containsKey(path)) return;
    try {
      final file = File(path);
      if (!await file.exists()) return;
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      imageCache[path] = frame.image;
    } catch (_) {}
  }

  Future<void> _loadSvgToCache(String nodeId, String svgRaw) async {
    try {
      final loader = SvgStringLoader(svgRaw);
      final info = await vg.loadPicture(loader, null);
      svgCache[nodeId] = info;
    } catch (_) {}
  }
}
