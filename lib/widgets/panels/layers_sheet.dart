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
        NodeType.polygon => Icons.hexagon_outlined,
        NodeType.star => Icons.star_outline,
        NodeType.line => Icons.horizontal_rule,
        NodeType.arrow => Icons.arrow_right_alt,
        NodeType.text => Icons.title,
        NodeType.image => Icons.image_outlined,
        NodeType.icon => Icons.interests_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EditorController>();
    final project = editor.project;
    final displayNodes = editor.nodes.reversed.toList();
    final selCount = editor.selectedNodeIds.length;

    return Container(
      height: 290,
      color: FroogTheme.surface.withOpacity(0.96),
      child: Column(
        children: [
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: FroogTheme.borderSubtle, width: 1),
              ),
            ),
            child: Row(
              children: [
                Text(
                  selCount > 1 ? 'Layers ($selCount)' : 'Layers',
                  style: FroogTheme.uiText(size: 11.5, weight: FontWeight.w600),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Multi-select',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: editor.toggleMultiSelectMode,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: editor.multiSelectMode
                            ? FroogTheme.accent
                            : FroogTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: FroogTheme.border, width: 0.7),
                      ),
                      child: const Icon(
                        Icons.checklist,
                        size: 12,
                        color: FroogTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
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
                                    horizontal: 6,
                                    vertical: 2,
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
                                      size: 9.5,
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
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: FroogTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: FroogTheme.border),
                              ),
                              child: const Icon(Icons.add, size: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  icon: const Icon(Icons.close, size: 15),
                  onPressed: editor.closePanel,
                ),
              ],
            ),
          ),

          Expanded(
            child: displayNodes.isEmpty
                ? Center(
                    child: Text(
                      'Empty page',
                      style: FroogTheme.uiText(
                        size: 11,
                        color: FroogTheme.textMuted,
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    itemCount: displayNodes.length,
                    onReorder: editor.reorderLayers,
                    itemBuilder: (ctx, i) {
                      final node = displayNodes[i];
                      final isSel = editor.selectedNodeIds.contains(node.id);
                      final indent = node.parentFrameId != null ? 14.0 : 0.0;

                      return Container(
                        key: ValueKey(node.id),
                        height: 34,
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
                          onTap: () => editor.selectNode(
                            node.id,
                            additive: editor.multiSelectMode,
                          ),
                          child: Padding(
                            padding: EdgeInsets.only(left: 10 + indent, right: 4),
                            child: Row(
                              children: [
                                Icon(
                                  _nodeIcon(node.type),
                                  size: 13.5,
                                  color: isSel
                                      ? FroogTheme.accent
                                      : FroogTheme.textMuted,
                                ),
                                const SizedBox(width: 6),
                                if (node.groupId != null)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 4),
                                    child: Icon(
                                      Icons.folder_outlined,
                                      size: 11,
                                      color: FroogTheme.accent,
                                    ),
                                  ),
                                Expanded(
                                  child: GestureDetector(
                                    onDoubleTap: () =>
                                        _showRenameDialog(ctx, editor, node),
                                    child: Text(
                                      node.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: FroogTheme.uiText(
                                        size: 11,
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
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  icon: Icon(
                                    node.locked
                                        ? Icons.lock_outline
                                        : Icons.lock_open_outlined,
                                    size: 13,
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
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  icon: Icon(
                                    node.visible
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 13,
                                    color: node.visible
                                        ? FroogTheme.textMuted
                                        : FroogTheme.textMuted.withOpacity(0.4),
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
                                    padding: EdgeInsets.symmetric(horizontal: 5),
                                    child: Icon(
                                      Icons.drag_indicator,
                                      size: 14,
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

          if (selCount > 0)
            Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: FroogTheme.border, width: 1)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  if (selCount >= 2) ...[
                    _miniAction(Icons.create_new_folder_outlined, 'Group', editor.groupSelected),
                    _miniAction(Icons.folder_off_outlined, 'Ungroup', editor.ungroupSelected),
                  ],
                  if (selCount >= 3) ...[
                    _miniAction(Icons.horizontal_distribute, 'Distribute H', editor.distributeHorizontal),
                    _miniAction(Icons.vertical_distribute, 'Distribute V', editor.distributeVertical),
                  ],
                  if (selCount == 1) ...[
                    _miniAction(Icons.arrow_upward, 'Forward', editor.bringForward),
                    _miniAction(Icons.arrow_downward, 'Backward', editor.sendBackward),
                    _miniAction(
                      Icons.edit_outlined,
                      'Rename',
                      () => _showRenameDialog(context, editor, editor.selectedNode!),
                    ),
                    _miniAction(Icons.copy_outlined, 'Duplicate', editor.duplicateSelected),
                  ],
                  _miniAction(
                    Icons.delete_outline,
                    'Delete',
                    editor.deleteSelected,
                    color: FroogTheme.danger,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _miniAction(
    IconData icon,
    String tip,
    VoidCallback onTap, {
    Color color = FroogTheme.textSecondary,
  }) {
    return Tooltip(
      message: tip,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Icon(icon, size: 15, color: color),
        ),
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
