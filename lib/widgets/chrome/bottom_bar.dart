import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/design_node.dart';
import '../../models/toolbar_settings.dart';
import '../../state/editor_controller.dart';
import '../../state/settings_controller.dart';
import '../../theme/froog_theme.dart';

/// True Figma UI3-style floating centered icon-only tool dock.
class FroogBottomBar extends StatelessWidget {
  final VoidCallback onFitCanvas;

  const FroogBottomBar({super.key, required this.onFitCanvas});

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EditorController>();
    final settings = context.watch<SettingsController>().settings;

    final items = <Widget>[];

    if (settings.undoRedoBar == BarLocation.bottom) {
      items.addAll([
        _dockBtn(
          icon: Icons.undo,
          tooltip: 'Undo',
          enabled: editor.canUndo,
          onTap: editor.undo,
        ),
        _dockBtn(
          icon: Icons.redo,
          tooltip: 'Redo',
          enabled: editor.canRedo,
          onTap: editor.redo,
        ),
        _divider(),
      ]);
    }

    if (settings.creationToolsBar == BarLocation.bottom) {
      items.addAll([
        _dockBtn(
          icon: Icons.near_me_outlined,
          tooltip: 'Move / Select',
          active: editor.activeTool == ActiveTool.select &&
              editor.openPanel == OpenPanel.none,
          onTap: () {
            editor.setTool(ActiveTool.select);
            editor.closePanel();
          },
        ),
        _dockBtn(
          icon: Icons.crop_free,
          tooltip: 'Frame & Assets',
          active: editor.openPanel == OpenPanel.assets,
          onTap: () => editor.togglePanel(OpenPanel.assets),
        ),
        _shapeMenuBtn(context, editor),
        _dockBtn(
          icon: Icons.title,
          tooltip: 'Text',
          onTap: () => editor.addNodeAtCenter(NodeType.text),
        ),
      ]);
    }

    if (settings.zoomBar == BarLocation.bottom) {
      items.addAll([
        _divider(),
        _dockBtn(
          icon: Icons.fit_screen,
          tooltip: 'Fit Canvas',
          onTap: onFitCanvas,
        ),
      ]);
    }

    if (settings.layersInspectBar == BarLocation.bottom) {
      if (items.isNotEmpty) items.add(_divider());
      items.addAll([
        _dockBtn(
          icon: Icons.layers_outlined,
          tooltip: 'Layers',
          active: editor.openPanel == OpenPanel.layers,
          onTap: () => editor.togglePanel(OpenPanel.layers),
        ),
        _dockBtn(
          icon: Icons.tune,
          tooltip: 'Properties',
          active: editor.openPanel == OpenPanel.inspector,
          onTap: () => editor.togglePanel(OpenPanel.inspector),
        ),
      ]);
    }

    if (items.isEmpty) {
      items.add(
        _dockBtn(
          icon: Icons.add,
          tooltip: 'Add',
          active: editor.openPanel == OpenPanel.assets,
          onTap: () => editor.togglePanel(OpenPanel.assets),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Center(
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: FroogTheme.surface.withOpacity(0.95),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: FroogTheme.border, width: 1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x80000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: items,
          ),
        ),
      ),
    );
  }

  Widget _divider() => Container(
        width: 1,
        height: 20,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        color: FroogTheme.border,
      );

  Widget _shapeMenuBtn(BuildContext context, EditorController editor) {
    return Tooltip(
      message: 'Shapes',
      child: PopupMenuButton<NodeType>(
        tooltip: '',
        color: FroogTheme.surface,
        elevation: 8,
        offset: const Offset(0, -230),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: FroogTheme.border, width: 1),
        ),
        onSelected: (type) => editor.addNodeAtCenter(type),
        itemBuilder: (_) => const [
          PopupMenuItem(
            height: 36,
            value: NodeType.rectangle,
            child: Row(
              children: [
                Icon(Icons.crop_square, size: 16, color: FroogTheme.textSecondary),
                SizedBox(width: 10),
                Text('Rectangle', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          PopupMenuItem(
            height: 36,
            value: NodeType.ellipse,
            child: Row(
              children: [
                Icon(Icons.circle_outlined, size: 16, color: FroogTheme.textSecondary),
                SizedBox(width: 10),
                Text('Ellipse', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          PopupMenuItem(
            height: 36,
            value: NodeType.polygon,
            child: Row(
              children: [
                Icon(Icons.hexagon_outlined, size: 16, color: FroogTheme.textSecondary),
                SizedBox(width: 10),
                Text('Polygon', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          PopupMenuItem(
            height: 36,
            value: NodeType.star,
            child: Row(
              children: [
                Icon(Icons.star_outline, size: 16, color: FroogTheme.textSecondary),
                SizedBox(width: 10),
                Text('Star', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          PopupMenuItem(
            height: 36,
            value: NodeType.line,
            child: Row(
              children: [
                Icon(Icons.horizontal_rule, size: 16, color: FroogTheme.textSecondary),
                SizedBox(width: 10),
                Text('Line', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          PopupMenuItem(
            height: 36,
            value: NodeType.arrow,
            child: Row(
              children: [
                Icon(Icons.arrow_right_alt, size: 16, color: FroogTheme.textSecondary),
                SizedBox(width: 10),
                Text('Arrow', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ],
        child: const SizedBox(
          width: 36,
          height: 34,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.crop_square, size: 17, color: FroogTheme.textSecondary),
              Icon(Icons.arrow_drop_up, size: 11, color: FroogTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dockBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool active = false,
    bool enabled = true,
  }) {
    final color = !enabled
        ? FroogTheme.textMuted.withOpacity(0.35)
        : (active ? FroogTheme.textPrimary : FroogTheme.textSecondary);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 36,
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: active ? FroogTheme.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}
