import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/design_node.dart';
import '../../state/editor_controller.dart';
import '../../state/settings_controller.dart';
import '../../theme/froog_theme.dart';
import 'canvas_painter.dart';

enum _GestureMode {
  idle,
  panCanvas,
  dragNode,
  resizeNode,
  pinchZoom,
}

enum _Handle {
  topLeft,
  topRight,
  bottomRight,
  bottomLeft,
}

class FroogCanvas extends StatefulWidget {
  const FroogCanvas({super.key});

  @override
  State<FroogCanvas> createState() => _FroogCanvasState();
}

class _FroogCanvasState extends State<FroogCanvas> {
  final Map<int, Offset> _pointers = {};
  _GestureMode _mode = _GestureMode.idle;

  Offset _downScreen = Offset.zero;
  Offset _lastScreen = Offset.zero;
  bool _passedSlop = false;
  bool _undoRecordedForGesture = false;
  _Handle? _activeHandle;
  DesignNode? _nodeStart;
  String? _hitCandidateId;

  DateTime? _lastTapTime;
  String? _lastTapNodeId;

  Offset _pinchStartPan = Offset.zero;
  double _pinchStartZoom = 1.0;
  Offset _pinchStartFocal = Offset.zero;
  double _pinchStartDist = 1.0;

  bool _didInitialFit = false;

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EditorController>();
    final settings = context.watch<SettingsController>().settings;
    final page = editor.activePage;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_didInitialFit && constraints.maxWidth > 0 && constraints.maxHeight > 0) {
          _didInitialFit = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            editor.fitToViewport(Size(constraints.maxWidth, constraints.maxHeight));
          });
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) => _onPointerDown(e, editor),
              onPointerMove: (e) => _onPointerMove(
                e,
                editor,
                settings.snapToGrid,
                settings.gridSize,
              ),
              onPointerUp: (e) => _onPointerUp(
                e,
                editor,
                Size(constraints.maxWidth, constraints.maxHeight),
              ),
              onPointerCancel: (e) => _onPointerUp(
                e,
                editor,
                Size(constraints.maxWidth, constraints.maxHeight),
              ),
              child: CustomPaint(
                size: Size(constraints.maxWidth, constraints.maxHeight),
                painter: FroogCanvasPainter(
                  nodes: editor.nodes,
                  selectedNodeIds: editor.selectedNodeIds,
                  primarySelectedId: editor.selectedNode?.id,
                  pan: editor.pan,
                  zoom: editor.zoom,
                  backgroundColor: page?.backgroundColor ?? 0xFF1E1E1E,
                  showGrid: settings.showGrid,
                  gridSize: settings.gridSize,
                  showSafeArea: settings.showSafeArea,
                  showDistances: editor.showDistances,
                  snapGuideX: editor.snapGuideX,
                  snapGuideY: editor.snapGuideY,
                  imageCache: editor.imageCache,
                  svgCache: editor.svgCache,
                ),
              ),
            ),

            if (editor.nodes.isEmpty)
              IgnorePointer(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.crop_free,
                        size: 28,
                        color: FroogTheme.textMuted,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Blank canvas',
                        style: FroogTheme.uiText(
                          size: 12,
                          weight: FontWeight.w500,
                          color: FroogTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  void _onPointerDown(PointerDownEvent e, EditorController editor) {
    _pointers[e.pointer] = e.localPosition;

    if (_pointers.length >= 2) {
      _mode = _GestureMode.pinchZoom;
      editor.snapGuideX = null;
      editor.snapGuideY = null;
      editor.showDistances = false;
      final pts = _pointers.values.toList();
      _pinchStartFocal = (pts[0] + pts[1]) / 2;
      _pinchStartDist = math.max(10.0, (pts[0] - pts[1]).distance);
      _pinchStartPan = editor.pan;
      _pinchStartZoom = editor.zoom;
      _activeHandle = null;
      _nodeStart = null;
      return;
    }

    _downScreen = e.localPosition;
    _lastScreen = e.localPosition;
    _passedSlop = false;
    _undoRecordedForGesture = false;
    _hitCandidateId = null;

    final canvasPt = editor.screenToCanvas(e.localPosition);
    final sel = editor.selectedNode;

    if (sel != null && !sel.locked && sel.visible && editor.selectedNodeIds.length == 1) {
      final handle = _hitTestHandle(sel, e.localPosition, editor);
      if (handle != null) {
        _mode = _GestureMode.resizeNode;
        _activeHandle = handle;
        _nodeStart = sel;
        return;
      }
    }

    final hit = _hitTestNode(editor.nodes, canvasPt);
    if (hit != null) {
      _hitCandidateId = hit.id;
      if (!editor.selectedNodeIds.contains(hit.id) || editor.multiSelectMode) {
        editor.selectNode(hit.id, additive: editor.multiSelectMode);
      }
      if (!hit.locked && !editor.multiSelectMode) {
        _mode = _GestureMode.dragNode;
        _nodeStart = hit;
      } else {
        _mode = _GestureMode.panCanvas;
      }
    } else {
      _mode = _GestureMode.panCanvas;
    }
  }

  void _onPointerMove(
    PointerMoveEvent e,
    EditorController editor,
    bool snapToGrid,
    double gridSize,
  ) {
    _pointers[e.pointer] = e.localPosition;

    if (_mode == _GestureMode.pinchZoom && _pointers.length >= 2) {
      final pts = _pointers.values.toList();
      final focal = (pts[0] + pts[1]) / 2;
      final dist = math.max(10.0, (pts[0] - pts[1]).distance);
      final scaleFactor = dist / _pinchStartDist;
      final nextZoom = (_pinchStartZoom * scaleFactor).clamp(0.1, 8.0);
      final canvasPtAtStart = (_pinchStartFocal - _pinchStartPan) / _pinchStartZoom;
      final nextPan = focal - canvasPtAtStart * nextZoom;
      editor.setCamera(nextPan, nextZoom);
      return;
    }

    if (_pointers.length != 1) return;

    final totalDelta = e.localPosition - _downScreen;
    final stepDelta = e.localPosition - _lastScreen;
    _lastScreen = e.localPosition;

    if (!_passedSlop && totalDelta.distance < 4.0) return;
    _passedSlop = true;

    if (_mode == _GestureMode.panCanvas) {
      editor.setCamera(editor.pan + stepDelta, editor.zoom);
      return;
    }

    if (_mode == _GestureMode.dragNode && _nodeStart != null) {
      if (!_undoRecordedForGesture) {
        editor.pushUndoSnapshot();
        _undoRecordedForGesture = true;
      }
      editor.showDistances = true;
      final start = _nodeStart!;

      if (start.type == NodeType.frame) {
        final stepCanvas = stepDelta / editor.zoom;
        editor.moveFrameWithChildren(start.id, stepCanvas.dx, stepCanvas.dy);
        return;
      }

      if (editor.selectedNodeIds.length > 1) {
        final stepCanvas = stepDelta / editor.zoom;
        editor.moveSelectedGroupBy(stepCanvas.dx, stepCanvas.dy);
        return;
      }

      final canvasDelta = totalDelta / editor.zoom;
      double nx = start.x + canvasDelta.dx;
      double ny = start.y + canvasDelta.dy;

      editor.snapGuideX = null;
      editor.snapGuideY = null;
      if (snapToGrid && gridSize >= 2) {
        nx = (nx / gridSize).round() * gridSize;
        ny = (ny / gridSize).round() * gridSize;
      }

      if (start.parentFrameId != null) {
        DesignNode? frame;
        for (final n in editor.nodes) {
          if (n.id == start.parentFrameId) {
            frame = n;
            break;
          }
        }
        if (frame != null) {
          final frameCx = frame.x + frame.width / 2;
          final nodeCx = nx + start.width / 2;
          if ((nodeCx - frameCx).abs() < 6.0) {
            nx = frameCx - start.width / 2;
            editor.snapGuideX = frameCx;
          }
          final frameCy = frame.y + frame.height / 2;
          final nodeCy = ny + start.height / 2;
          if ((nodeCy - frameCy).abs() < 6.0) {
            ny = frameCy - start.height / 2;
            editor.snapGuideY = frameCy;
          }
        }
      }

      editor.updateNode(start.copyWith(x: nx, y: ny));
      return;
    }

    if (_mode == _GestureMode.resizeNode &&
        _nodeStart != null &&
        _activeHandle != null) {
      if (!_undoRecordedForGesture) {
        editor.pushUndoSnapshot();
        _undoRecordedForGesture = true;
      }
      final s = _nodeStart!;
      final d = totalDelta / editor.zoom;
      double x = s.x;
      double y = s.y;
      double w = s.width;
      double h = s.height;

      switch (_activeHandle!) {
        case _Handle.topLeft:
          x = s.x + d.dx;
          y = s.y + d.dy;
          w = s.width - d.dx;
          h = s.height - d.dy;
          break;
        case _Handle.topRight:
          y = s.y + d.dy;
          w = s.width + d.dx;
          h = s.height - d.dy;
          break;
        case _Handle.bottomRight:
          w = s.width + d.dx;
          h = s.height + d.dy;
          break;
        case _Handle.bottomLeft:
          x = s.x + d.dx;
          w = s.width - d.dx;
          h = s.height + d.dy;
          break;
      }

      if (w < 12) {
        if (_activeHandle == _Handle.topLeft || _activeHandle == _Handle.bottomLeft) {
          x = s.x + s.width - 12;
        }
        w = 12;
      }
      if (h < 12) {
        if (_activeHandle == _Handle.topLeft || _activeHandle == _Handle.topRight) {
          y = s.y + s.height - 12;
        }
        h = 12;
      }

      if (s.aspectLocked && s.height > 0) {
        h = w / (s.width / s.height);
      }

      if (snapToGrid && gridSize >= 2) {
        w = (w / gridSize).round() * gridSize;
        h = (h / gridSize).round() * gridSize;
      }

      editor.updateNode(
        s.copyWith(
          x: x,
          y: y,
          width: math.max(12.0, w),
          height: math.max(12.0, h),
        ),
      );
    }
  }

  void _onPointerUp(PointerEvent e, EditorController editor, Size viewport) {
    _pointers.remove(e.pointer);

    if (_pointers.isEmpty) {
      final now = DateTime.now();
      final isDoubleTap = _lastTapTime != null &&
          now.difference(_lastTapTime!).inMilliseconds < 320 &&
          _lastTapNodeId == _hitCandidateId;

      if (!_passedSlop) {
        if (_hitCandidateId == null && _mode == _GestureMode.panCanvas) {
          if (isDoubleTap) {
            editor.fitToViewport(viewport);
          } else {
            editor.selectNode(null);
          }
        } else if (isDoubleTap && _hitCandidateId != null) {
          final sel = editor.selectedNode;
          if (sel != null && sel.type == NodeType.text) {
            _showEditTextDialog(context, editor, sel);
          }
        }
        _lastTapTime = now;
        _lastTapNodeId = _hitCandidateId;
      }

      if (_undoRecordedForGesture) {
        if (_mode == _GestureMode.dragNode && editor.selectedNodeIds.length == 1) {
          editor.updateParentForSelected();
        }
        editor.saveProject();
      }
      editor.snapGuideX = null;
      editor.snapGuideY = null;
      editor.showDistances = false;
      _mode = _GestureMode.idle;
      _activeHandle = null;
      _nodeStart = null;
      _undoRecordedForGesture = false;
      _passedSlop = false;
    } else if (_pointers.length == 1 && _mode == _GestureMode.pinchZoom) {
      _mode = _GestureMode.idle;
    }
  }

  void _showEditTextDialog(
    BuildContext context,
    EditorController editor,
    DesignNode node,
  ) {
    final ctrl = TextEditingController(text: node.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Edit Text',
          style: FroogTheme.uiText(size: 13, weight: FontWeight.w600),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 3,
          style: FroogTheme.uiText(size: 12),
          decoration: const InputDecoration(
            isDense: true,
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: FroogTheme.accent),
            onPressed: () {
              editor.updateNode(
                node.copyWith(text: ctrl.text),
                recordUndo: true,
                persist: true,
              );
              Navigator.pop(ctx);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  _Handle? _hitTestHandle(
    DesignNode node,
    Offset screenPos,
    EditorController editor,
  ) {
    const hitRadius = 28.0;
    final tl = editor.canvasToScreen(node.rect.topLeft);
    final tr = editor.canvasToScreen(node.rect.topRight);
    final br = editor.canvasToScreen(node.rect.bottomRight);
    final bl = editor.canvasToScreen(node.rect.bottomLeft);

    if ((screenPos - br).distance <= hitRadius) return _Handle.bottomRight;
    if ((screenPos - tr).distance <= hitRadius) return _Handle.topRight;
    if ((screenPos - bl).distance <= hitRadius) return _Handle.bottomLeft;
    if ((screenPos - tl).distance <= hitRadius) return _Handle.topLeft;
    return null;
  }

  DesignNode? _hitTestNode(List<DesignNode> nodes, Offset canvasPt) {
    for (int i = nodes.length - 1; i >= 0; i--) {
      final n = nodes[i];
      if (!n.visible || n.type == NodeType.frame) continue;
      if (n.rect.inflate(6).contains(canvasPt)) return n;
    }
    for (int i = nodes.length - 1; i >= 0; i--) {
      final n = nodes[i];
      if (!n.visible || n.type != NodeType.frame) continue;
      if (n.rect.contains(canvasPt)) return n;
    }
    return null;
  }
}
