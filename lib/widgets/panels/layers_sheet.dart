import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/design_node.dart';
import '../../state/editor_controller.dart';
import '../../theme/froog_theme.dart';

class LayersSheet extends StatelessWidget {
  const LayersSheet({super.key});

  IconData _nodeIcon(NodeType type) => switch (type) {
        NodeType.frame => Icons.crop_free,
        NodeType.rectangle => Icons.crop_square,
        NodeType.ellipse => Icons.circle_outlined,
        NodeType.line => Icons.horizontal_rule,
        NodeType.text => Icons.text_fields,
        NodeType.image => Icons.image_outlined,
        NodeType.icon => Icons.star_outline,
      };

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EditorController>();
    final project = editor.project;
    final displayNodes = editor.nodes.reversed.toList();

    return Container(
      height: 290,
      decoration: const BoxDecoration(
        color: FroogTheme.surface,
        border: Border(top: BorderSide(color: FroogTheme.border, width: 1)),
      ),
      child: Column(
        children: [
          // Header + Page switcher
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: FroogTheme.borderSubtle, width: 1),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'Layers',
                  style: FroogTheme.uiText(size: 12, weight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                if (project != null)
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (int i = 0; i < project.pages.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: () => editor.switchPage(i),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i == editor.activePageIndex
                                        ? FroogTheme.accentSoft
                                        : FroogTheme.surfaceElevated,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: i == editor.activePageIndex
                                          ? FroogTheme.accent
                                          : FroogTheme.border,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    project.pages[i].name,
                                    style: FroogTheme.uiText(
                                      size: 10,
                                      color: i == editor.activePageIndex
                                          ? FroogTheme.accent
                                          : FroogTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          InkWell(
                            onTap: editor.addPage,
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: FroogTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: FroogTheme.border),
                              ),
                              child: const Icon(Icons.add, size: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: editor.closePanel,
                ),
              ],
            ),
          ),

          // Layer list
          Expanded(
            child: displayNodes.isEmpty
                ? Center(
                    child: Text(
                      'No layers yet. Add a Frame or Shape.',
                      style: FroogTheme.uiText(
                        size: 11.5,
                        color: FroogTheme.textMuted,
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    itemCount: displayNodes.length,
                    onReorder: editor.reorderLayers,
                    itemBuilder: (ctx, i) {
                      final node = displayNodes[i];
                      final isSel = editor.selectedNode?.id == node.id;
                      final indent = node.parentFrameId != null ? 16.0 : 0.0;

                      return Container(
                        key: ValueKey(node.id),
                        height: 36,
                        decoration: BoxDecoration(
                          color: isSel ? FroogTheme.accentSoft : Colors.transparent,
                          border: const Border(
                            bottom: BorderSide(
                              color: FroogTheme.borderSubtle,
                              width: 0.5,
                            ),
                          ),
                        ),
                        child: InkWell(
                          onTap: () => editor.selectNode(node.id),
                          child: Padding(
                            padding: EdgeInsets.only(left: 10 + indent, right: 4),
                            child: Row(
                              children: [
                                Icon(
                                  _nodeIcon(node.type),
                                  size: 14,
                                  color: isSel
                                      ? FroogTheme.accent
                                      : FroogTheme.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: GestureDetector(
                                    onDoubleTap: () =>
                                        _showRenameDialog(ctx, editor, node),
                                    child: Text(
                                      node.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: FroogTheme.uiText(
                                        size: 11.5,
                                        color: node.visible
                                            ? (isSel
                                                ? FroogTheme.textPrimary
                                                : FroogTheme.textSecondary)
                                            : FroogTheme.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 26,
                                    minHeight: 26,
                                  ),
                                  icon: Icon(
                                    node.locked
                                        ? Icons.lock_outline
                                        : Icons.lock_open_outlined,
                                    size: 13.5,
                                    color: node.locked
                                        ? FroogTheme.warning
                                        : FroogTheme.textMuted,
                                  ),
                                  onPressed: () => editor.updateNode(
                                    node.copyWith(locked: !node.locked),
                                    recordUndo: true,
                                    persist: true,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 26,
                                    minHeight: 26,
                                  ),
                                  icon: Icon(
                                    node.visible
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 13.5,
                                    color: node.visible
                                        ? FroogTheme.textMuted
                                        : FroogTheme.textMuted.withOpacity(0.45),
                                  ),
                                  onPressed: () => editor.updateNode(
                                    node.copyWith(visible: !node.visible),
                                    recordUndo: true,
                                    persist: true,
                                  ),
                                ),
                                ReorderableDragStartListener(
                                  index: i,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 6),
                                    child: Icon(
                                      Icons.drag_indicator,
                                      size: 15,
                                      color: FroogTheme.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Action bar for selected layer
          if (editor.selectedNode != null)
            Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: FroogTheme.border, width: 1)),
              ),
              child: Row(
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 13),
                    label: Text('Rename', style: FroogTheme.uiText(size: 10.5)),
                    onPressed: () =>
                        _showRenameDialog(context, editor, editor.selectedNode!),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.copy_outlined, size: 13),
                    label: Text('Duplicate', style: FroogTheme.uiText(size: 10.5)),
                    onPressed: editor.duplicateSelected,
                  ),
                  const Spacer(),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 13.5,
                      color: FroogTheme.danger,
                    ),
                    label: Text(
                      'Delete',
                      style: FroogTheme.uiText(
                        size: 10.5,
                        color: FroogTheme.danger,
                      ),
                    ),
                    onPressed: editor.deleteSelected,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showRenameDialog(
    BuildContext context,
    EditorController editor,
    DesignNode node,
  ) {
    final ctrl = TextEditingController(text: node.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Rename Layer',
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
              final next = ctrl.text.trim();
              if (next.isNotEmpty) {
                editor.updateNode(
                  node.copyWith(name: next),
                  recordUndo: true,
                  persist: true,
                );
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
