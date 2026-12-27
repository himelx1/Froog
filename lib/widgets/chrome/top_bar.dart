import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/design_node.dart';
import '../../models/toolbar_settings.dart';
import '../../screens/settings_screen.dart';
import '../../services/export_service.dart';
import '../../state/editor_controller.dart';
import '../../state/settings_controller.dart';
import '../../theme/froog_theme.dart';

/// True Figma UI3-style floating top pill islands (icon-only, no joined bar).
class FroogTopBar extends StatelessWidget {
  final VoidCallback onFitCanvas;

  const FroogTopBar({super.key, required this.onFitCanvas});

  BoxDecoration get _pillDeco => BoxDecoration(
        color: FroogTheme.surface.withOpacity(0.94),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: FroogTheme.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EditorController>();
    final settings = context.watch<SettingsController>().settings;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
      child: Row(
        children: [
          // Left floating pill: Back + Project Name + Auto-save dot
          Flexible(
            child: Container(
              height: 38,
              decoration: _pillDeco,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _iconBtn(
                    icon: Icons.chevron_left,
                    tooltip: 'Projects',
                    onTap: () async {
                      await editor.saveProject();
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                  Flexible(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () => _showRenameProjectDialog(context, editor),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                editor.project?.name ?? 'Froog',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: FroogTheme.uiText(
                                  size: 11.5,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: editor.isSaving
                                    ? FroogTheme.warning
                                    : FroogTheme.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Right floating pill: Actions (icon-only)
          Container(
            height: 38,
            decoration: _pillDeco,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (settings.undoRedoBar == BarLocation.top) ...[
                  _iconBtn(
                    icon: Icons.undo,
                    tooltip: 'Undo',
                    enabled: editor.canUndo,
                    onTap: editor.undo,
                  ),
                  _iconBtn(
                    icon: Icons.redo,
                    tooltip: 'Redo',
                    enabled: editor.canRedo,
                    onTap: editor.redo,
                  ),
                ],
                if (settings.zoomBar == BarLocation.top)
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: onFitCanvas,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Text(
                        '${(editor.zoom * 100).round()}%',
                        style: FroogTheme.numText(
                          size: 10.5,
                          color: FroogTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                if (settings.layersInspectBar == BarLocation.top) ...[
                  _iconBtn(
                    icon: Icons.layers_outlined,
                    tooltip: 'Layers',
                    active: editor.openPanel == OpenPanel.layers,
                    onTap: () => editor.togglePanel(OpenPanel.layers),
                  ),
                  _iconBtn(
                    icon: Icons.tune,
                    tooltip: 'Properties',
                    active: editor.openPanel == OpenPanel.inspector,
                    onTap: () => editor.togglePanel(OpenPanel.inspector),
                  ),
                ],
                if (settings.creationToolsBar == BarLocation.top) ...[
                  _iconBtn(
                    icon: Icons.crop_free,
                    tooltip: 'Frames & Assets',
                    active: editor.openPanel == OpenPanel.assets,
                    onTap: () => editor.togglePanel(OpenPanel.assets),
                  ),
                  _iconBtn(
                    icon: Icons.crop_square,
                    tooltip: 'Rectangle',
                    onTap: () => editor.addNodeAtCenter(NodeType.rectangle),
                  ),
                  _iconBtn(
                    icon: Icons.title,
                    tooltip: 'Text',
                    onTap: () => editor.addNodeAtCenter(NodeType.text),
                  ),
                ],
                _iconBtn(
                  icon: Icons.ios_share,
                  tooltip: 'Export',
                  onTap: () => _showExportMenu(context, editor),
                ),
                _iconBtn(
                  icon: Icons.settings_outlined,
                  tooltip: 'Settings',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool enabled = true,
    bool active = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: active ? FroogTheme.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            size: 16.5,
            color: !enabled
                ? FroogTheme.textMuted.withOpacity(0.35)
                : (active ? FroogTheme.textPrimary : FroogTheme.textSecondary),
          ),
        ),
      ),
    );
  }

  void _showRenameProjectDialog(BuildContext context, EditorController editor) {
    final ctrl = TextEditingController(text: editor.project?.name ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Rename Project',
          style: FroogTheme.uiText(size: 13, weight: FontWeight.w600),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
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
              editor.renameProject(ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showExportMenu(BuildContext context, EditorController editor) {
    final frame = editor.selectedOrFirstFrame;
    showModalBottomSheet(
      context: context,
      backgroundColor: FroogTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (frame != null) ...[
              ListTile(
                dense: true,
                leading: const Icon(Icons.image_outlined, size: 18),
                title: Text(
                  'Export "${frame.name}" as PNG (2×)',
                  style: FroogTheme.uiText(size: 12),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final f = await ExportService.exportFrameToPng(
                      frame: frame,
                      allNodes: editor.nodes,
                      imageCache: editor.imageCache,
                      pixelRatio: 2.0,
                    );
                    await ExportService.shareFile(f, '${frame.name}.png');
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Export failed: $e')),
                    );
                  }
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.code, size: 18),
                title: Text(
                  'Export "${frame.name}" as SVG',
                  style: FroogTheme.uiText(size: 12),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final f = await ExportService.exportFrameToSvg(
                      frame: frame,
                      allNodes: editor.nodes,
                    );
                    await ExportService.shareFile(f, '${frame.name}.svg');
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Export failed: $e')),
                    );
                  }
                },
              ),
            ],
            if (editor.project != null)
              ListTile(
                dense: true,
                leading: const Icon(Icons.data_object, size: 18),
                title: Text(
                  'Export Project JSON',
                  style: FroogTheme.uiText(size: 12),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final f =
                        await ExportService.exportProjectJson(editor.project!);
                    await ExportService.shareFile(
                      f,
                      '${editor.project!.name}.froog.json',
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Export failed: $e')),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
