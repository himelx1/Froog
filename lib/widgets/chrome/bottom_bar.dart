import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/design_node.dart';
import '../../models/toolbar_settings.dart';
import '../../state/editor_controller.dart';
import '../../state/settings_controller.dart';
import '../../theme/froog_theme.dart';

class FroogBottomBar extends StatelessWidget {
  final VoidCallback onFitCanvas;

  const FroogBottomBar({super.key, required this.onFitCanvas});

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EditorController>();
    final settings = context.watch<SettingsController>().settings;

    final children = <Widget>[];

    if (settings.undoRedoBar == BarLocation.bottom) {
      children.addAll([
        _toolBtn(
          icon: Icons.undo,
          label: 'Undo',
          enabled: editor.canUndo,
          onTap: editor.undo,
        ),
        _toolBtn(
          icon: Icons.redo,
          label: 'Redo',
          enabled: editor.canRedo,
          onTap: editor.redo,
        ),
      ]);
    }

    if (settings.creationToolsBar == BarLocation.bottom) {
      children.addAll([
        _toolBtn(
          icon: Icons.near_me_outlined,
          label: 'Select',
          active: editor.activeTool == ActiveTool.select &&
              editor.openPanel == OpenPanel.none,
          onTap: () {
            editor.setTool(ActiveTool.select);
            editor.closePanel();
          },
        ),
        _toolBtn(
          icon: Icons.crop_free,
          label: 'Frame',
          active: editor.openPanel == OpenPanel.assets,
          onTap: () => editor.togglePanel(OpenPanel.assets),
        ),
        _toolBtn(
          icon: Icons.crop_square,
          label: 'Rect',
          onTap: () => editor.addNodeAtCenter(NodeType.rectangle),
        ),
        _toolBtn(
          icon: Icons.circle_outlined,
          label: 'Circle',
          onTap: () => editor.addNodeAtCenter(NodeType.ellipse),
        ),
        _toolBtn(
          icon: Icons.text_fields,
          label: 'Text',
          onTap: () => editor.addNodeAtCenter(NodeType.text),
        ),
        _toolBtn(
          icon: Icons.horizontal_rule,
          label: 'Line',
          onTap: () => editor.addNodeAtCenter(NodeType.line),
        ),
      ]);
    }

    if (settings.zoomBar == BarLocation.bottom) {
      children.add(
        _toolBtn(
          icon: Icons.fit_screen,
          label: '${(editor.zoom * 100).round()}%',
          onTap: onFitCanvas,
        ),
      );
    }

    if (settings.layersInspectBar == BarLocation.bottom) {
      children.addAll([
        _toolBtn(
          icon: Icons.layers_outlined,
          label: 'Layers',
          active: editor.openPanel == OpenPanel.layers,
          onTap: () => editor.togglePanel(OpenPanel.layers),
        ),
        _toolBtn(
          icon: Icons.tune,
          label: 'Style',
          active: editor.openPanel == OpenPanel.inspector,
          onTap: () => editor.togglePanel(OpenPanel.inspector),
        ),
      ]);
    }

    if (children.isEmpty) {
      children.add(
        _toolBtn(
          icon: Icons.crop_free,
          label: 'Assets',
          active: editor.openPanel == OpenPanel.assets,
          onTap: () => editor.togglePanel(OpenPanel.assets),
        ),
      );
    }

    return Container(
      height: FroogTheme.bottomBarHeight,
      decoration: const BoxDecoration(
        color: FroogTheme.surface,
        border: Border(
          top: BorderSide(color: FroogTheme.border, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: children,
      ),
    );
  }

  Widget _toolBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
    bool enabled = true,
  }) {
    final color = !enabled
        ? FroogTheme.textMuted.withOpacity(0.4)
        : (active ? FroogTheme.accent : FroogTheme.textSecondary);
    return Expanded(
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Container(
          decoration: BoxDecoration(
            color: active ? FroogTheme.accentSoft : Colors.transparent,
            border: active
                ? const Border(
                    top: BorderSide(color: FroogTheme.accent, width: 2),
                  )
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: FroogTheme.uiText(
                  size: 9.0,
                  weight: active ? FontWeight.w600 : FontWeight.w400,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
