import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/design_node.dart';
import '../../state/editor_controller.dart';
import '../../theme/froog_theme.dart';

class LayersSheet extends StatefulWidget {
  const LayersSheet({super.key});

  @override
  State<LayersSheet> createState() => _LayersSheetState();
}

class _LayersSheetState extends State<LayersSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  IconData _nodeIcon(NodeType type) => switch (type) {
        NodeType.frame => Icons.crop_free,
        NodeType.rectangle => Icons.crop_square,
        NodeType.ellipse => Icons.circle_outlined,
        NodeType.polygon => Icons.hexagon_outlined,
        NodeType.star => Icons.star_outline,
        NodeType.path => Icons.gesture,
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
    final rawNodes = editor.nodes.reversed.toList();
    final displayNodes = _query.isEmpty
        ? rawNodes
        : rawNodes
            .where((n) =>
                n.name.toLowerCase().contains(_query) ||
                n.type.name.toLowerCase().contains(_query))
            .toList();
    final selCount = editor.selectedNodeIds.length;
    final sel = editor.selectedNode;

    return Container(
      height: 318,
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
                                      size: 10,
                                      weight: i == editor.activePageIndex
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: i == editor.activePageIndex
                                          ? FroogTheme.textPrimary
                                          : FroogTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          InkWell(
                            borderRadius: BorderRadius.circular(4),
                            onTap: editor.addPage,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: FroogTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: FroogTheme.border,
                                  width: 0.8,
                                ),
                              ),
                              child: const Icon(
                                Icons.add,
                                size: 12,
                                color: FroogTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                IconButton(
                  onPressed: editor.closePanel,
                  icon: const Icon(Icons.close, size: 15),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  color: FroogTheme.textSecondary,
                ),
              ],
            ),
          ),
          // Search box
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 5, 8, 4),
            child: SizedBox(
              height: 26,
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                style: FroogTheme.uiText(size: 10.5),
                decoration: InputDecoration(
                  hintText: 'Search layers...',
                  hintStyle: FroogTheme.uiText(
                    size: 10.5,
                    color: FroogTheme.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 13,
                    color: FroogTheme.textMuted,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? InkWell(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          child: const Icon(
                            Icons.clear,
                            size: 12,
                            color: FroogTheme.textMuted,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: FroogTheme.canvasBg,
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5),
                    borderSide: const BorderSide(color: FroogTheme.borderSubtle),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5),
                    borderSide: const BorderSide(color: FroogTheme.borderSubtle),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5),
                    borderSide: const BorderSide(color: FroogTheme.accent),
                  ),
                ),
              ),
            ),
          ),
          // Multi-select Group / Distribute / Boolean bar
          if (selCount >= 2)
            Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(
                color: FroogTheme.surfaceElevated,
                border: Border(
                  bottom: BorderSide(color: FroogTheme.borderSubtle, width: 1),
                ),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _miniBtn(Icons.folder_zip_outlined, 'Group', editor.groupSelected),
                    const SizedBox(width: 5),
                    _miniBtn(Icons.folder_open_outlined, 'Ungroup', editor.ungroupSelected),
                    if (selCount >= 3) ...[
                      const SizedBox(width: 5),
                      _miniBtn(Icons.horizontal_distribute, 'Dist H', editor.distributeHorizontal),
                      const SizedBox(width: 5),
                      _miniBtn(Icons.vertical_distribute, 'Dist V', editor.distributeVertical),
                    ],
                    const SizedBox(width: 8),
                    _miniBtn(Icons.add_box_outlined, 'Union', () => editor.applyBooleanOp(BooleanOp.union)),
                    const SizedBox(width: 4),
                    _miniBtn(Icons.indeterminate_check_box_outlined, 'Sub', () => editor.applyBooleanOp(BooleanOp.subtract)),
                    const SizedBox(width: 4),
                    _miniBtn(Icons.filter_none, 'Int', () => editor.applyBooleanOp(BooleanOp.intersect)),
                    const SizedBox(width: 4),
                    _miniBtn(Icons.flip_to_front, 'Excl', () => editor.applyBooleanOp(BooleanOp.exclude)),
                  ],
                ),
              ),
            ),
          Expanded(
            child: displayNodes.isEmpty
                ? Center(
                    child: Text(
                      _query.isEmpty
                          ? 'No layers yet. Tap a tool to create one.'
                          : 'No layers match "$_query".',
                      style: FroogTheme.uiText(
                        size: 11,
                        color: FroogTheme.textMuted,
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    itemCount: displayNodes.length,
                    onReorder: (oldRev, newRev) {
                      if (_query.isNotEmpty) return;
                      final len = editor.nodes.length;
                      final oldIdx = len - 1 - oldRev;
                      var newIdx = len - 1 - newRev;
                      if (newRev > oldRev) newIdx += 1;
                      editor.reorderLayers(oldIdx, newIdx.clamp(0, len));
                    },
                    itemBuilder: (context, index) {
                      final node = displayNodes[index];
                      final selected = editor.selectedNodeIds.contains(node.id);
                      final isChild = node.parentFrameId != null;
                      final hasGroup = node.groupId != null;

                      return Material(
                        key: ValueKey(node.id),
                        color: selected
                            ? FroogTheme.accentSoft
                            : Colors.transparent,
                        child: InkWell(
                          onTap: () => editor.selectNode(
                            node.id,
                            additive: editor.multiSelectMode,
                          ),
                          onLongPress: () =>
                              _showRenameDialog(context, editor, node),
                          child: Container(
                            height: 31,
                            padding: EdgeInsets.only(
                              left: isChild ? 26 : 10,
                              right: 6,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                left: selected
                                    ? const BorderSide(
                                        color: FroogTheme.accent,
                                        width: 2.5,
                                      )
                                    : BorderSide.none,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  node.isMainComponent
                                      ? Icons.diamond_outlined
                                      : _nodeIcon(node.type),
                                  size: 13,
                                  color: node.isMainComponent
                                      ? const Color(0xFF9747FF)
                                      : selected
                                          ? FroogTheme.accent
                                          : FroogTheme.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    node.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FroogTheme.uiText(
                                      size: 11,
                                      weight: selected
                                          ? FontWeight.w500
                                          : FontWeight.w400,
                                      color: node.visible
                                          ? (selected
                                              ? FroogTheme.textPrimary
                                              : FroogTheme.textSecondary)
                                          : FroogTheme.textMuted,
                                    ),
                                  ),
                                ),
                                if (node.isMask)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 4),
                                    child: Icon(
                                      Icons.masks_outlined,
                                      size: 11,
                                      color: FroogTheme.accent,
                                    ),
                                  ),
                                if (node.mainComponentId != null)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 4),
                                    child: Icon(
                                      Icons.diamond,
                                      size: 10,
                                      color: Color(0xFF9747FF),
                                    ),
                                  ),
                                if (hasGroup)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 4),
                                    child: Icon(
                                      Icons.folder_outlined,
                                      size: 11,
                                      color: FroogTheme.textMuted,
                                    ),
                                  ),
                                IconButton(
                                  onPressed: () => editor.updateNode(
                                    node.copyWith(locked: !node.locked),
                                    recordUndo: true,
                                    persist: true,
                                  ),
                                  icon: Icon(
                                    node.locked
                                        ? Icons.lock
                                        : Icons.lock_open_outlined,
                                    size: 12,
                                    color: node.locked
                                        ? FroogTheme.warning
                                        : FroogTheme.textMuted,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => editor.updateNode(
                                    node.copyWith(visible: !node.visible),
                                    recordUndo: true,
                                    persist: true,
                                  ),
                                  icon: Icon(
                                    node.visible
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 12,
                                    color: node.visible
                                        ? FroogTheme.textMuted
                                        : FroogTheme.danger,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                ),
                                if (_query.isEmpty)
                                  ReorderableDragStartListener(
                                    index: index,
                                    child: const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 4),
                                      child: Icon(
                                        Icons.drag_indicator,
                                        size: 13,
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
          if (sel != null)
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(
                color: FroogTheme.surfaceElevated,
                border: Border(
                  top: BorderSide(color: FroogTheme.borderSubtle, width: 1),
                ),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _miniBtn(
                      Icons.edit_outlined,
                      'Rename',
                      () => _showRenameDialog(context, editor, sel),
                    ),
                    const SizedBox(width: 5),
                    _miniBtn(Icons.copy_outlined, 'Dup', editor.duplicateSelected),
                    const SizedBox(width: 5),
                    _miniBtn(Icons.format_paint_outlined, 'Copy St', editor.copyStyleFromSelected),
                    if (editor.hasStyleClipboard) ...[
                      const SizedBox(width: 5),
                      _miniBtn(Icons.paste_outlined, 'Paste St', editor.pasteStyleToSelected),
                    ],
                    const SizedBox(width: 5),
                    _miniBtn(
                      Icons.masks_outlined,
                      sel.isMask ? 'Unmask' : 'Mask',
                      editor.toggleMaskForSelected,
                    ),
                    const SizedBox(width: 5),
                    if (!sel.isMainComponent && sel.mainComponentId == null)
                      _miniBtn(
                        Icons.diamond_outlined,
                        'Comp',
                        editor.createComponentFromSelected,
                      )
                    else if (sel.isMainComponent) ...[
                      _miniBtn(
                        Icons.add_box_outlined,
                        'Inst',
                        () => editor.placeComponentInstance(sel.id),
                      ),
                      const SizedBox(width: 5),
                      _miniBtn(
                        Icons.sync,
                        'Sync',
                        () => editor.syncComponentInstances(sel.id),
                      ),
                    ],
                    const SizedBox(width: 8),
                    _miniBtn(
                      Icons.delete_outline,
                      'Delete',
                      editor.deleteSelected,
                      color: FroogTheme.danger,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _miniBtn(
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color color = FroogTheme.textPrimary,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 3),
            Text(label, style: FroogTheme.uiText(size: 10, color: color)),
          ],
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
