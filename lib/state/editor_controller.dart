import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:uuid/uuid.dart';
import '../models/design_node.dart';
import '../models/device_preset.dart';
import '../models/project_model.dart';
import '../services/export_service.dart';
import '../services/project_storage_service.dart';

enum ActiveTool {
  select,
  frame,
  rectangle,
  ellipse,
  line,
  arrow,
  polygon,
  star,
  pen,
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
  static const int _maxHistory = 50;

  FroogProject? _project;
  int _activePageIndex = 0;
  String? _selectedNodeId;
  final Set<String> _multiSelectedIds = {};
  bool _multiSelectMode = false;

  ActiveTool _activeTool = ActiveTool.select;
  OpenPanel _openPanel = OpenPanel.none;
  bool _saving = false;
  DateTime? _lastSavedAt;
  Timer? _saveDebounce;

  // Camera transform
  Offset _pan = Offset.zero;
  double _zoom = 1.0;

  // Snap & measurement guides rendered during active drag
  double? snapGuideX;
  double? snapGuideY;
  bool showDistances = false;
  bool showRulers = false;
  bool eyedropperActive = false;
  bool _undoBatchActive = false;

  // Clipboard (copy/paste layers & copy/paste style)
  List<DesignNode> _clipboardNodes = [];
  DesignNode? _styleClipboard;

  // Undo/Redo snapshots
  final List<List<DesignNode>> _undoStack = [];
  final List<List<DesignNode>> _redoStack = [];

  // Runtime caches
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
  bool get isSaving => _saving;
  bool get multiSelectMode => _multiSelectMode;
  DateTime? get lastSavedAt => _lastSavedAt;
  bool get hasClipboard => _clipboardNodes.isNotEmpty;
  bool get hasStyleClipboard => _styleClipboard != null;
  List<CanvasGuide> get activeGuides => activePage?.guides ?? const [];

  Set<String> get selectedNodeIds {
    final s = Set<String>.from(_multiSelectedIds);
    if (_selectedNodeId != null) s.add(_selectedNodeId!);
    return s;
  }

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

  List<DesignNode> get selectedNodesList =>
      nodes.where((n) => selectedNodeIds.contains(n.id)).toList();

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

  void toggleMultiSelectMode() {
    _multiSelectMode = !_multiSelectMode;
    if (!_multiSelectMode) {
      _multiSelectedIds.clear();
    }
    notifyListeners();
  }

  void selectNode(String? id, {bool additive = false}) {
    if (id == null) {
      _selectedNodeId = null;
      _multiSelectedIds.clear();
      notifyListeners();
      return;
    }
    if (additive || _multiSelectMode) {
      if (_multiSelectedIds.contains(id)) {
        _multiSelectedIds.remove(id);
        if (_selectedNodeId == id) {
          _selectedNodeId = _multiSelectedIds.isNotEmpty
              ? _multiSelectedIds.first
              : null;
        }
      } else {
        if (_selectedNodeId != null) _multiSelectedIds.add(_selectedNodeId!);
        _multiSelectedIds.add(id);
        _selectedNodeId = id;
      }
    } else {
      _multiSelectedIds.clear();
      _selectedNodeId = id;
      // Auto-select siblings in same group
      final target = selectedNode;
      if (target?.groupId != null) {
        for (final n in nodes) {
          if (n.groupId == target!.groupId) {
            _multiSelectedIds.add(n.id);
          }
        }
      }
    }
    notifyListeners();
  }

  // ---- Project & Pages (100% BLANK NEW PROJECT) ----

  Future<FroogProject> createNewProject(String name) async {
    final project = FroogProject(
      id: _uuid.v4(),
      name: name.trim().isEmpty ? 'Untitled' : name.trim(),
      updatedAt: DateTime.now(),
      pages: [
        DesignPage(
          id: _uuid.v4(),
          name: 'Page 1',
          nodes: const [],
        ),
      ],
    );
    await ProjectStorageService.saveProject(project);
    openProject(project);
    return project;
  }

  Future<FroogProject> importProjectJson(String rawJson) async {
    final parsed = ExportService.parseProjectJson(rawJson);
    final imported = parsed.copyWith(
      id: _uuid.v4(),
      updatedAt: DateTime.now(),
    );
    await ProjectStorageService.saveProject(imported);
    openProject(imported);
    return imported;
  }

  void openProject(FroogProject project) {
    _project = project;
    _activePageIndex = 0;
    _selectedNodeId = null;
    _multiSelectedIds.clear();
    _multiSelectMode = false;
    _undoStack.clear();
    _redoStack.clear();
    _activeTool = ActiveTool.select;
    _openPanel = OpenPanel.none;
    _lastSavedAt = project.updatedAt;
    _preloadMediaCaches();
    notifyListeners();
  }

  void _scheduleAutoSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 350), () {
      saveProject();
    });
  }

  Future<void> saveProject() async {
    _saveDebounce?.cancel();
    final p = _project;
    if (p == null) return;
    _saving = true;
    final updated = p.copyWith(updatedAt: DateTime.now());
    _project = updated;
    await ProjectStorageService.saveProject(updated);
    _saving = false;
    _lastSavedAt = updated.updatedAt;
    notifyListeners();
  }

  void renameProject(String newName) {
    final p = _project;
    if (p == null || newName.trim().isEmpty) return;
    _project = p.copyWith(name: newName.trim(), updatedAt: DateTime.now());
    saveProject();
    notifyListeners();
  }

  void addColorToken(int argb) {
    final p = _project;
    if (p == null) return;
    if (p.colorTokens.contains(argb)) return;
    _project = p.copyWith(colorTokens: [...p.colorTokens, argb]);
    saveProject();
    notifyListeners();
  }

  void removeColorToken(int argb) {
    final p = _project;
    if (p == null) return;
    _project = p.copyWith(
      colorTokens: p.colorTokens.where((c) => c != argb).toList(),
    );
    saveProject();
    notifyListeners();
  }

  void addPage() {
    final p = _project;
    if (p == null) return;
    final newPage = DesignPage(
      id: _uuid.v4(),
      name: 'Page ${p.pages.length + 1}',
      nodes: const [],
    );
    _project = p.copyWith(pages: [...p.pages, newPage]);
    _activePageIndex = p.pages.length;
    _selectedNodeId = null;
    _multiSelectedIds.clear();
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
    _multiSelectedIds.clear();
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
    if (_undoBatchActive) return;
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
    final ids = newNodes.map((n) => n.id).toSet();
    if (_selectedNodeId != null && !ids.contains(_selectedNodeId)) {
      _selectedNodeId = null;
    }
    _multiSelectedIds.removeWhere((id) => !ids.contains(id));
  }

  // ---- Camera ----

  void setCamera(Offset pan, double zoom) {
    _pan = pan;
    _zoom = zoom.clamp(0.1, 8.0);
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
    const padX = 48.0;
    const padY = 140.0;
    final zx = (viewport.width - padX) / math.max(1, frame.width);
    final zy = (viewport.height - padY) / math.max(1, frame.height);
    _zoom = math.min(zx, zy).clamp(0.15, 2.0);
    final centerCanvas =
        Offset(frame.x + frame.width / 2, frame.y + frame.height / 2);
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
      fill: const FillStyle(color: 0xFF141416),
      stroke: const StrokeStyle(color: 0xFF3E3E42, width: 1, enabled: true),
      clipContent: true,
    );
    _replaceNodes([...nodes, frame]);
    selectNode(frame.id);
    _activeTool = ActiveTool.select;
    saveProject();
    notifyListeners();
  }

  void addCustomFrame(String name, double width, double height, double radius) {
    addFrameFromPreset(
      DevicePreset(
        brand: 'Custom',
        name: name.trim().isEmpty ? 'Custom Frame' : name.trim(),
        width: width.clamp(32, 3840),
        height: height.clamp(32, 3840),
        cornerRadius: radius.clamp(0, 256),
      ),
    );
  }

  void addNodeAtCenter(NodeType type, {String? customName}) {
    pushUndoSnapshot();
    final parent = selectedOrFirstFrame;
    final cx = parent != null ? parent.x + parent.width / 2 : 0.0;
    final cy = parent != null ? parent.y + parent.height / 2 : 0.0;

    final DesignNode node;
    switch (type) {
      case NodeType.frame:
        addFrameFromPreset(DevicePresets.all[4]);
        return;
      case NodeType.rectangle:
        node = DesignNode(
          id: _uuid.v4(),
          name: customName ?? 'Rectangle',
          type: NodeType.rectangle,
          parentFrameId: parent?.id,
          x: cx - 70,
          y: cy - 45,
          width: 140,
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
      case NodeType.polygon:
        node = DesignNode(
          id: _uuid.v4(),
          name: customName ?? 'Polygon',
          type: NodeType.polygon,
          parentFrameId: parent?.id,
          x: cx - 45,
          y: cy - 45,
          width: 90,
          height: 90,
          sides: 6,
          fill: const FillStyle(color: 0xFF14AE5C),
        );
        break;
      case NodeType.path:
        addSampleBezierIcon();
        return;
      case NodeType.star:
        node = DesignNode(
          id: _uuid.v4(),
          name: customName ?? 'Star',
          type: NodeType.star,
          parentFrameId: parent?.id,
          x: cx - 45,
          y: cy - 45,
          width: 90,
          height: 90,
          sides: 5,
          starInnerRatio: 0.45,
          fill: const FillStyle(color: 0xFFFFCD29),
        );
        break;
      case NodeType.line:
        node = DesignNode(
          id: _uuid.v4(),
          name: customName ?? 'Line',
          type: NodeType.line,
          parentFrameId: parent?.id,
          x: cx - 80,
          y: cy,
          width: 160,
          height: 4,
          fill: const FillStyle(color: 0xFFD4D4D8),
          stroke: const StrokeStyle(color: 0xFFD4D4D8, width: 2, enabled: true),
        );
        break;
      case NodeType.arrow:
        node = DesignNode(
          id: _uuid.v4(),
          name: customName ?? 'Arrow',
          type: NodeType.arrow,
          parentFrameId: parent?.id,
          x: cx - 75,
          y: cy - 10,
          width: 150,
          height: 20,
          fill: const FillStyle(color: 0xFFFFFFFF),
          stroke: const StrokeStyle(color: 0xFFFFFFFF, width: 2.5, enabled: true),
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
          width: 160,
          height: 36,
          text: 'Text',
          fontFamily: 'Poppins',
          fontSize: 20,
          fontWeight: 600,
          fill: const FillStyle(color: 0xFFFFFFFF),
        );
        break;
      case NodeType.image:
      case NodeType.icon:
        return;
    }

    _replaceNodes([...nodes, node]);
    selectNode(node.id);
    _activeTool = ActiveTool.select;
    saveProject();
    notifyListeners();
  }

  Future<void> addImageNode(String filePath) async {
    pushUndoSnapshot();
    final parent = selectedOrFirstFrame;
    final cx = parent != null ? parent.x + parent.width / 2 : 0.0;
    final cy = parent != null ? parent.y + parent.height / 2 : 0.0;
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
    selectNode(node.id);
    saveProject();
    notifyListeners();
  }

  Future<void> addIconNode(String iconName, String svgRaw) async {
    pushUndoSnapshot();
    final parent = selectedOrFirstFrame;
    final cx = parent != null ? parent.x + parent.width / 2 : 0.0;
    final cy = parent != null ? parent.y + parent.height / 2 : 0.0;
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
    selectNode(node.id);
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
          name: 'AppBar',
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
          name: 'Bottom Nav',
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
          name: 'Card',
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
          name: 'Button',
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
          name: 'Button Label',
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
          name: 'Input',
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
          text: 'Placeholder...',
          fontSize: 13,
          fontWeight: 400,
          fill: const FillStyle(color: 0xFF888891),
        ));
        break;
    }

    if (added.isNotEmpty) {
      _replaceNodes([...nodes, ...added]);
      selectNode(added.first.id);
      saveProject();
      notifyListeners();
    }
  }

  void updateNode(DesignNode updated, {bool recordUndo = false, bool persist = false}) {
    if (recordUndo) pushUndoSnapshot();
    final next = nodes.map((n) => n.id == updated.id ? updated : n).toList();
    _replaceNodes(next);
    if (persist) {
      saveProject();
    } else {
      _scheduleAutoSave();
    }
    notifyListeners();
  }

  void moveSelectedGroupBy(double dx, double dy) {
    final ids = selectedNodeIds;
    if (ids.isEmpty) return;
    final next = nodes.map((n) {
      if (ids.contains(n.id)) {
        return n.copyWith(x: n.x + dx, y: n.y + dy);
      }
      return n;
    }).toList();
    _replaceNodes(next);
    _scheduleAutoSave();
    notifyListeners();
  }

  void groupSelected() {
    final ids = selectedNodeIds;
    if (ids.length < 2) return;
    pushUndoSnapshot();
    final gid = _uuid.v4();
    final next = nodes.map((n) {
      if (ids.contains(n.id) && n.type != NodeType.frame) {
        return n.copyWith(groupId: gid);
      }
      return n;
    }).toList();
    _replaceNodes(next);
    saveProject();
    notifyListeners();
  }

  void ungroupSelected() {
    final ids = selectedNodeIds;
    if (ids.isEmpty) return;
    pushUndoSnapshot();
    final next = nodes.map((n) {
      if (ids.contains(n.id)) {
        return n.copyWith(groupId: null);
      }
      return n;
    }).toList();
    _replaceNodes(next);
    saveProject();
    notifyListeners();
  }

  void distributeHorizontal() {
    final list = selectedNodesList..sort((a, b) => a.x.compareTo(b.x));
    if (list.length < 3) return;
    pushUndoSnapshot();
    final first = list.first;
    final last = list.last;
    final totalW = list.fold<double>(0, (sum, n) => sum + n.width);
    final gap = ((last.x + last.width) - first.x - totalW) / (list.length - 1);
    double cursor = first.x;
    final map = <String, double>{};
    for (final n in list) {
      map[n.id] = cursor;
      cursor += n.width + gap;
    }
    final next = nodes.map((n) => map.containsKey(n.id) ? n.copyWith(x: map[n.id]) : n).toList();
    _replaceNodes(next);
    saveProject();
    notifyListeners();
  }

  void distributeVertical() {
    final list = selectedNodesList..sort((a, b) => a.y.compareTo(b.y));
    if (list.length < 3) return;
    pushUndoSnapshot();
    final first = list.first;
    final last = list.last;
    final totalH = list.fold<double>(0, (sum, n) => sum + n.height);
    final gap = ((last.y + last.height) - first.y - totalH) / (list.length - 1);
    double cursor = first.y;
    final map = <String, double>{};
    for (final n in list) {
      map[n.id] = cursor;
      cursor += n.height + gap;
    }
    final next = nodes.map((n) => map.containsKey(n.id) ? n.copyWith(y: map[n.id]) : n).toList();
    _replaceNodes(next);
    saveProject();
    notifyListeners();
  }

  void updateParentForSelected() {
    final sel = selectedNode;
    if (sel == null || sel.type == NodeType.frame) return;
    final center = sel.rect.center;
    String? newParentId;
    for (int i = nodes.length - 1; i >= 0; i--) {
      final n = nodes[i];
      if (n.type == NodeType.frame && n.visible && n.rect.contains(center)) {
        newParentId = n.id;
        break;
      }
    }
    if (newParentId != sel.parentFrameId) {
      updateNode(sel.copyWith(parentFrameId: newParentId), persist: true);
    }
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
      groupId: null,
    );
    _replaceNodes([...nodes, dup]);
    selectNode(dup.id);
    if (dup.iconSvgRaw != null && dup.iconSvgRaw!.isNotEmpty) {
      _loadSvgToCache(dup.id, dup.iconSvgRaw!);
    }
    saveProject();
    notifyListeners();
  }

  void deleteSelected() {
    final ids = selectedNodeIds;
    if (ids.isEmpty) return;
    pushUndoSnapshot();
    final next = nodes
        .where((n) => !ids.contains(n.id) && !ids.contains(n.parentFrameId))
        .toList();
    _replaceNodes(next);
    _selectedNodeId = null;
    _multiSelectedIds.clear();
    saveProject();
    notifyListeners();
  }

  void bringForward() {
    final sel = selectedNode;
    if (sel == null) return;
    final idx = nodes.indexWhere((n) => n.id == sel.id);
    if (idx < 0 || idx >= nodes.length - 1) return;
    pushUndoSnapshot();
    final next = List<DesignNode>.from(nodes);
    final item = next.removeAt(idx);
    next.insert(idx + 1, item);
    _replaceNodes(next);
    saveProject();
    notifyListeners();
  }

  void sendBackward() {
    final sel = selectedNode;
    if (sel == null) return;
    final idx = nodes.indexWhere((n) => n.id == sel.id);
    if (idx <= 0) return;
    pushUndoSnapshot();
    final next = List<DesignNode>.from(nodes);
    final item = next.removeAt(idx);
    next.insert(idx - 1, item);
    _replaceNodes(next);
    saveProject();
    notifyListeners();
  }

  void bringToFront() {
    final sel = selectedNode;
    if (sel == null) return;
    pushUndoSnapshot();
    final next = List<DesignNode>.from(nodes)..removeWhere((n) => n.id == sel.id)..add(sel);
    _replaceNodes(next);
    saveProject();
    notifyListeners();
  }

  void sendToBack() {
    final sel = selectedNode;
    if (sel == null) return;
    pushUndoSnapshot();
    final next = [sel, ...nodes.where((n) => n.id != sel.id)];
    _replaceNodes(next);
    saveProject();
    notifyListeners();
  }

  void reorderLayers(int oldIndexDisplay, int newIndexDisplay) {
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
    pushUndoSnapshot();
    final updatedFrame = sel.copyWith(
      name: preset.name,
      width: preset.width,
      height: preset.height,
      cornerRadius: CornerRadius.all(preset.cornerRadius),
    );
    _replaceNodes(_applyConstraintsForFrameResize(sel, updatedFrame));
    if (updatedFrame.autoLayoutDirection != AutoLayoutDirection.none) {
      applyAutoLayout(updatedFrame.id, recordUndo: false);
    }
    _scheduleAutoSave();
    notifyListeners();
  }

  List<DesignNode> _applyConstraintsForFrameResize(
    DesignNode oldFrame,
    DesignNode newFrame,
  ) {
    final dw = newFrame.width - oldFrame.width;
    final dh = newFrame.height - oldFrame.height;
    return nodes.map((n) {
      if (n.id == newFrame.id) return newFrame;
      if (n.parentFrameId != newFrame.id) return n;

      double nx = n.x;
      double ny = n.y;
      double nw = n.width;
      double nh = n.height;

      final relX = n.x - oldFrame.x;
      final relY = n.y - oldFrame.y;

      switch (n.constraintH) {
        case ConstraintH.left:
          nx = newFrame.x + relX;
          break;
        case ConstraintH.right:
          nx = newFrame.x + relX + dw;
          break;
        case ConstraintH.leftRight:
          nx = newFrame.x + relX;
          nw = math.max(4.0, n.width + dw);
          break;
        case ConstraintH.center:
          nx = newFrame.x + relX + dw / 2;
          break;
        case ConstraintH.scale:
          final sx = oldFrame.width > 0 ? newFrame.width / oldFrame.width : 1.0;
          nx = newFrame.x + relX * sx;
          nw = math.max(4.0, n.width * sx);
          break;
      }

      switch (n.constraintV) {
        case ConstraintV.top:
          ny = newFrame.y + relY;
          break;
        case ConstraintV.bottom:
          ny = newFrame.y + relY + dh;
          break;
        case ConstraintV.topBottom:
          ny = newFrame.y + relY;
          nh = math.max(4.0, n.height + dh);
          break;
        case ConstraintV.center:
          ny = newFrame.y + relY + dh / 2;
          break;
        case ConstraintV.scale:
          final sy =
              oldFrame.height > 0 ? newFrame.height / oldFrame.height : 1.0;
          ny = newFrame.y + relY * sy;
          nh = math.max(4.0, n.height * sy);
          break;
      }

      return n.copyWith(x: nx, y: ny, width: nw, height: nh);
    }).toList();
  }

  // ===== v4 Coalesced Undo =====
  void beginUndoBatch() {
    if (!_undoBatchActive) {
      pushUndoSnapshot();
      _undoBatchActive = true;
    }
  }

  void endUndoBatch() {
    _undoBatchActive = false;
  }

  // ===== v4 Rulers, Guides & Eyedropper =====
  void toggleRulers() {
    showRulers = !showRulers;
    notifyListeners();
  }

  void toggleEyedropper() {
    eyedropperActive = !eyedropperActive;
    notifyListeners();
  }

  void addGuide(bool isHorizontal, double position) {
    final page = activePage;
    if (page == null || _project == null) return;
    final nextGuides = List<CanvasGuide>.from(page.guides)
      ..add(CanvasGuide(
        id: _uuid.v4(),
        isHorizontal: isHorizontal,
        position: position,
      ));
    final pages = List<DesignPage>.from(_project!.pages);
    pages[_activePageIndex] = page.copyWith(guides: nextGuides);
    _project = _project!.copyWith(pages: pages, updatedAt: DateTime.now());
    _scheduleAutoSave();
    notifyListeners();
  }

  void removeGuide(String id) {
    final page = activePage;
    if (page == null || _project == null) return;
    final nextGuides = page.guides.where((g) => g.id != id).toList();
    final pages = List<DesignPage>.from(_project!.pages);
    pages[_activePageIndex] = page.copyWith(guides: nextGuides);
    _project = _project!.copyWith(pages: pages, updatedAt: DateTime.now());
    _scheduleAutoSave();
    notifyListeners();
  }

  void clearGuides() {
    final page = activePage;
    if (page == null || _project == null) return;
    final pages = List<DesignPage>.from(_project!.pages);
    pages[_activePageIndex] = page.copyWith(guides: const []);
    _project = _project!.copyWith(pages: pages, updatedAt: DateTime.now());
    _scheduleAutoSave();
    notifyListeners();
  }

  // ===== v4 Auto-Layout Engine =====
  void applyAutoLayout(String frameId, {bool recordUndo = true}) {
    DesignNode? frame;
    try {
      frame = nodes.firstWhere((n) => n.id == frameId && n.type == NodeType.frame);
    } catch (_) {
      return;
    }
    if (frame.autoLayoutDirection == AutoLayoutDirection.none) return;
    final children = nodes.where((n) => n.parentFrameId == frameId).toList();
    if (children.isEmpty) return;

    if (recordUndo) pushUndoSnapshot();

    final isRow = frame.autoLayoutDirection == AutoLayoutDirection.row;
    final gap = frame.autoLayoutGap;
    final padL = frame.autoLayoutPadLeft;
    final padT = frame.autoLayoutPadTop;
    final padR = frame.autoLayoutPadRight;
    final padB = frame.autoLayoutPadBottom;
    final innerW = math.max(10.0, frame.width - padL - padR);
    final innerH = math.max(10.0, frame.height - padT - padB);

    final totalMain = children.fold<double>(
          0.0,
          (sum, c) => sum + (isRow ? c.width : c.height),
        ) +
        gap * (children.length - 1);

    final availMain = isRow ? innerW : innerH;
    double cursor = (isRow ? frame.x + padL : frame.y + padT);
    double dynamicGap = gap;

    switch (frame.autoLayoutAlign) {
      case AutoLayoutAlign.start:
        break;
      case AutoLayoutAlign.center:
        cursor += (availMain - totalMain) / 2;
        break;
      case AutoLayoutAlign.end:
        cursor += (availMain - totalMain);
        break;
      case AutoLayoutAlign.spaceBetween:
        if (children.length > 1) {
          final rawSum = children.fold<double>(
            0.0,
            (sum, c) => sum + (isRow ? c.width : c.height),
          );
          dynamicGap = math.max(0.0, (availMain - rawSum) / (children.length - 1));
        }
        break;
    }

    final updates = <String, DesignNode>{};
    for (final c in children) {
      double cx = c.x;
      double cy = c.y;
      if (isRow) {
        cx = cursor;
        switch (frame.autoLayoutCrossAlign) {
          case AutoLayoutAlign.center:
            cy = frame.y + padT + (innerH - c.height) / 2;
            break;
          case AutoLayoutAlign.end:
            cy = frame.y + padT + innerH - c.height;
            break;
          case AutoLayoutAlign.start:
          case AutoLayoutAlign.spaceBetween:
            cy = frame.y + padT;
            break;
        }
        cursor += c.width + dynamicGap;
      } else {
        cy = cursor;
        switch (frame.autoLayoutCrossAlign) {
          case AutoLayoutAlign.center:
            cx = frame.x + padL + (innerW - c.width) / 2;
            break;
          case AutoLayoutAlign.end:
            cx = frame.x + padL + innerW - c.width;
            break;
          case AutoLayoutAlign.start:
          case AutoLayoutAlign.spaceBetween:
            cx = frame.x + padL;
            break;
        }
        cursor += c.height + dynamicGap;
      }
      updates[c.id] = c.copyWith(x: cx, y: cy);
    }

    _replaceNodes(nodes.map((n) => updates[n.id] ?? n).toList());
    _scheduleAutoSave();
    notifyListeners();
  }

  // ===== v4 Copy/Paste & Style Transfer =====
  void copySelected() {
    final ids = selectedNodeIds;
    if (ids.isEmpty) return;
    _clipboardNodes = nodes.where((n) => ids.contains(n.id)).toList();
    notifyListeners();
  }

  void pasteClipboard() {
    if (_clipboardNodes.isEmpty) return;
    pushUndoSnapshot();
    final idMap = <String, String>{};
    for (final n in _clipboardNodes) {
      idMap[n.id] = _uuid.v4();
    }
    final pasted = _clipboardNodes.map((n) {
      final newParent =
          n.parentFrameId != null ? (idMap[n.parentFrameId!] ?? n.parentFrameId) : null;
      return n.copyWith(
        id: idMap[n.id]!,
        name: '${n.name} Copy',
        parentFrameId: newParent,
        x: n.x + 20,
        y: n.y + 20,
      );
    }).toList();
    final next = List<DesignNode>.from(nodes)..addAll(pasted);
    _replaceNodes(next);
    _selectedNodeId = pasted.first.id;
    _multiSelectedIds
      ..clear()
      ..addAll(pasted.map((e) => e.id));
    _scheduleAutoSave();
    notifyListeners();
  }

  void copyStyleFromSelected() {
    final sel = selectedNode;
    if (sel == null) return;
    _styleClipboard = sel;
    notifyListeners();
  }

  void pasteStyleToSelected() {
    final style = _styleClipboard;
    final ids = selectedNodeIds;
    if (style == null || ids.isEmpty) return;
    pushUndoSnapshot();
    final next = nodes.map((n) {
      if (!ids.contains(n.id)) return n;
      return n.copyWith(
        fill: style.fill,
        stroke: style.stroke,
        shadow: style.shadow,
        opacity: style.opacity,
        blendMode: style.blendMode,
        cornerRadius: style.cornerRadius,
        layerBlur: style.layerBlur,
        backgroundBlur: style.backgroundBlur,
      );
    }).toList();
    _replaceNodes(next);
    _scheduleAutoSave();
    notifyListeners();
  }

  // ===== v4 Masking =====
  void toggleMaskForSelected() {
    final sel = selectedNode;
    if (sel == null) return;
    updateNode(sel.copyWith(isMask: !sel.isMask), recordUndo: true, persist: true);
  }

  // ===== v4 Components & Instances =====
  void createComponentFromSelected() {
    final sel = selectedNode;
    if (sel == null) return;
    updateNode(
      sel.copyWith(isMainComponent: true, mainComponentId: null),
      recordUndo: true,
      persist: true,
    );
  }

  void placeComponentInstance(String mainComponentId) {
    DesignNode? main;
    try {
      main = nodes.firstWhere((n) => n.id == mainComponentId);
    } catch (_) {
      return;
    }
    pushUndoSnapshot();
    final inst = main.copyWith(
      id: _uuid.v4(),
      name: '${main.name} (Inst)',
      isMainComponent: false,
      mainComponentId: main.id,
      x: main.x + 28,
      y: main.y + 28,
    );
    _replaceNodes(List<DesignNode>.from(nodes)..add(inst));
    _selectedNodeId = inst.id;
    _scheduleAutoSave();
    notifyListeners();
  }

  void syncComponentInstances(String mainComponentId) {
    DesignNode? main;
    try {
      main = nodes.firstWhere((n) => n.id == mainComponentId);
    } catch (_) {
      return;
    }
    pushUndoSnapshot();
    final next = nodes.map((n) {
      if (n.mainComponentId != mainComponentId) return n;
      return n.copyWith(
        width: main!.width,
        height: main.height,
        fill: main.fill,
        stroke: main.stroke,
        shadow: main.shadow,
        cornerRadius: main.cornerRadius,
        opacity: main.opacity,
        blendMode: main.blendMode,
        fontFamily: main.fontFamily,
        fontSize: main.fontSize,
        fontWeight: main.fontWeight,
        lineHeight: main.lineHeight,
        letterSpacing: main.letterSpacing,
      );
    }).toList();
    _replaceNodes(next);
    _scheduleAutoSave();
    notifyListeners();
  }

  // ===== v4 Text Style Tokens =====
  void addTextStyleToken(String name) {
    final sel = selectedNode;
    if (sel == null || sel.type != NodeType.text || _project == null) return;
    final token = TextStyleToken(
      id: _uuid.v4(),
      name: name.trim().isEmpty ? 'Style' : name.trim(),
      fontFamily: sel.fontFamily,
      fontSize: sel.fontSize,
      fontWeight: sel.fontWeight,
      lineHeight: sel.lineHeight,
      letterSpacing: sel.letterSpacing,
    );
    final next = List<TextStyleToken>.from(_project!.textStyles)..add(token);
    _project = _project!.copyWith(textStyles: next, updatedAt: DateTime.now());
    _scheduleAutoSave();
    notifyListeners();
  }

  void removeTextStyleToken(String id) {
    if (_project == null) return;
    final next = _project!.textStyles.where((t) => t.id != id).toList();
    _project = _project!.copyWith(textStyles: next, updatedAt: DateTime.now());
    _scheduleAutoSave();
    notifyListeners();
  }

  void applyTextStyleToSelected(TextStyleToken token) {
    final sel = selectedNode;
    if (sel == null || sel.type != NodeType.text) return;
    updateNode(
      sel.copyWith(
        fontFamily: token.fontFamily,
        fontSize: token.fontSize,
        fontWeight: token.fontWeight,
        lineHeight: token.lineHeight,
        letterSpacing: token.letterSpacing,
      ),
      recordUndo: true,
      persist: true,
    );
  }

  // ===== v4 Vector Pen Path & Boolean Operations =====
  void addPenPath(List<BezierPoint> points, {bool closed = true}) {
    if (points.length < 2) return;
    pushUndoSnapshot();
    double minX = points.first.x, maxX = points.first.x;
    double minY = points.first.y, maxY = points.first.y;
    for (final pt in points) {
      if (pt.x < minX) minX = pt.x;
      if (pt.x > maxX) maxX = pt.x;
      if (pt.y < minY) minY = pt.y;
      if (pt.y > maxY) maxY = pt.y;
    }
    final w = math.max(24.0, maxX - minX);
    final h = math.max(24.0, maxY - minY);
    final normalized = points
        .map((pt) => BezierPoint(
              x: (pt.x - minX) / w,
              y: (pt.y - minY) / h,
              handleInX: (pt.handleInX - minX) / w,
              handleInY: (pt.handleInY - minY) / h,
              handleOutX: (pt.handleOutX - minX) / w,
              handleOutY: (pt.handleOutY - minY) / h,
            ))
        .toList();
    final node = DesignNode(
      id: _uuid.v4(),
      name: 'Vector Path',
      type: NodeType.path,
      x: minX,
      y: minY,
      width: w,
      height: h,
      pathPoints: normalized,
      pathClosed: closed,
      fill: FillStyle(color: 0xFF0D99FF, enabled: closed),
      stroke: StrokeStyle(color: 0xFFFFFFFF, width: 2.0, enabled: !closed),
    );
    _replaceNodes(List<DesignNode>.from(nodes)..add(node));
    _selectedNodeId = node.id;
    _activeTool = ActiveTool.select;
    _scheduleAutoSave();
    notifyListeners();
  }

  void addSampleBezierIcon() {
    final cx = (-_pan.dx) / _zoom;
    final cy = (-_pan.dy) / _zoom;
    final pts = <BezierPoint>[
      BezierPoint(x: cx + 60, y: cy, handleInX: cx + 25, handleInY: cy, handleOutX: cx + 95, handleOutY: cy),
      BezierPoint(x: cx + 120, y: cy + 55, handleInX: cx + 120, handleInY: cy + 20, handleOutX: cx + 120, handleOutY: cy + 90),
      BezierPoint(x: cx + 60, y: cy + 115, handleInX: cx + 95, handleInY: cy + 100, handleOutX: cx + 25, handleOutY: cy + 100),
      BezierPoint(x: cx, y: cy + 55, handleInX: cx, handleInY: cy + 90, handleOutX: cx, handleOutY: cy + 20),
    ];
    addPenPath(pts, closed: true);
  }

  void applyBooleanOp(BooleanOp op) {
    final ids = selectedNodeIds;
    if (ids.length < 2) return;
    final selNodes = nodes.where((n) => ids.contains(n.id)).toList();
    if (selNodes.length < 2) return;
    pushUndoSnapshot();

    final opLabel = op.name[0].toUpperCase() + op.name.substring(1);
    double minX = selNodes.first.x, minY = selNodes.first.y;
    double maxX = selNodes.first.x + selNodes.first.width;
    double maxY = selNodes.first.y + selNodes.first.height;
    for (final n in selNodes) {
      minX = math.min(minX, n.x);
      minY = math.min(minY, n.y);
      maxX = math.max(maxX, n.x + n.width);
      maxY = math.max(maxY, n.y + n.height);
    }

    final gid = _uuid.v4();
    final updated = nodes.map((n) {
      if (!ids.contains(n.id)) return n;
      return n.copyWith(groupId: gid, booleanOp: op);
    }).toList();

    final marker = DesignNode(
      id: _uuid.v4(),
      name: '$opLabel Shape',
      type: NodeType.rectangle,
      parentFrameId: selNodes.first.parentFrameId,
      groupId: gid,
      booleanOp: op,
      x: minX,
      y: minY,
      width: math.max(12.0, maxX - minX),
      height: math.max(12.0, maxY - minY),
      fill: selNodes.first.fill,
      stroke: selNodes.first.stroke,
      cornerRadius: selNodes.first.cornerRadius,
    );
    updated.add(marker);
    _replaceNodes(updated);
    _selectedNodeId = marker.id;
    _multiSelectedIds
      ..clear()
      ..add(marker.id);
    _scheduleAutoSave();
    notifyListeners();
  }

  void moveFrameWithChildren(String frameId, double dx, double dy) {
    final next = nodes.map((n) {
      if (n.id == frameId || n.parentFrameId == frameId) {
        return n.copyWith(x: n.x + dx, y: n.y + dy);
      }
      return n;
    }).toList();
    _replaceNodes(next);
    _scheduleAutoSave();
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
