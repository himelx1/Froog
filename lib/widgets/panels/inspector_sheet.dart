import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/design_node.dart';
import '../../models/device_preset.dart';
import '../../services/cdn_asset_service.dart';
import '../../services/code_inspect_service.dart';
import '../../services/export_service.dart';
import '../../state/editor_controller.dart';
import '../../state/settings_controller.dart';
import '../../theme/froog_theme.dart';
import '../common/froog_controls.dart';
import 'color_picker_dialog.dart';

class InspectorSheet extends StatefulWidget {
  const InspectorSheet({super.key});

  @override
  State<InspectorSheet> createState() => _InspectorSheetState();
}

class _InspectorSheetState extends State<InspectorSheet> {
  int _tab = 0;
  bool _transparentExport = false;
  bool _codeFlutter = false;

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EditorController>();
    final settingsCtrl = context.watch<SettingsController>();
    final node = editor.selectedNode;

    return Container(
      height: 320,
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
                if (node == null)
                  Text(
                    'Canvas',
                    style: FroogTheme.uiText(size: 11.5, weight: FontWeight.w600),
                  )
                else ...[
                  _tabButton('Design', 0),
                  _tabButton('Style', 1),
                  _tabButton('Effects', 2),
                ],
                const Spacer(),
                if (node != null)
                  Flexible(
                    child: Text(
                      node.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FroogTheme.uiText(
                        size: 10,
                        color: FroogTheme.textMuted,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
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
            child: node == null
                ? _buildCanvasSettings(context, editor, settingsCtrl)
                : switch (_tab) {
                    0 => _buildDesignTab(context, editor, node),
                    1 => _buildStyleTab(context, editor, node),
                    _ => _buildEffectsTab(context, editor, node),
                  },
          ),
        ],
      ),
    );
  }

  Widget _tabButton(String label, int index) {
    final isSel = _tab == index;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isSel ? FroogTheme.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            label,
            style: FroogTheme.uiText(
              size: 11,
              weight: isSel ? FontWeight.w600 : FontWeight.w400,
              color: isSel ? FroogTheme.accent : FroogTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCanvasSettings(
    BuildContext context,
    EditorController editor,
    SettingsController settingsCtrl,
  ) {
    final page = editor.activePage;
    final s = settingsCtrl.settings;
    return ListView(
      children: [
        FroogSection(
          title: 'Canvas Background',
          children: [
            FroogColorRow(
              label: 'Canvas',
              argbColor: page?.backgroundColor ?? 0xFF1E1E1E,
              onTap: () async {
                final picked = await showFroogFillPicker(
                  context,
                  initial: FillStyle(color: page?.backgroundColor ?? 0xFF1E1E1E),
                  allowGradients: false,
                );
                if (picked != null) {
                  editor.updatePageBackground(picked.color);
                }
              },
            ),
          ],
        ),
        FroogSection(
          title: 'Grid & Guides',
          children: [
            FroogToggle(
              label: 'Show Dot Grid',
              value: s.showGrid,
              onChanged: (v) => settingsCtrl.update(s.copyWith(showGrid: v)),
            ),
            FroogToggle(
              label: 'Snap to Grid',
              value: s.snapToGrid,
              onChanged: (v) => settingsCtrl.update(s.copyWith(snapToGrid: v)),
            ),
            FroogSlider(
              label: 'Grid Step',
              value: s.gridSize,
              min: 4,
              max: 32,
              formatter: (v) => '${v.round()}px',
              onChanged: (v) =>
                  settingsCtrl.update(s.copyWith(gridSize: v.roundToDouble())),
            ),
            FroogToggle(
              label: 'Show Safe Area Guides',
              value: s.showSafeArea,
              onChanged: (v) => settingsCtrl.update(s.copyWith(showSafeArea: v)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDesignTab(
    BuildContext context,
    EditorController editor,
    DesignNode node,
  ) {
    return ListView(
      children: [
        if (node.parentFrameId != null)
          FroogSection(
            title: 'Alignment & Order',
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _toolTile(Icons.align_horizontal_left, () => editor.alignSelected(AlignmentAction.left)),
                  _toolTile(Icons.align_horizontal_center, () => editor.alignSelected(AlignmentAction.centerH)),
                  _toolTile(Icons.align_horizontal_right, () => editor.alignSelected(AlignmentAction.right)),
                  _toolTile(Icons.align_vertical_top, () => editor.alignSelected(AlignmentAction.top)),
                  _toolTile(Icons.align_vertical_center, () => editor.alignSelected(AlignmentAction.centerV)),
                  _toolTile(Icons.align_vertical_bottom, () => editor.alignSelected(AlignmentAction.bottom)),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _toolTile(Icons.flip_to_front, editor.bringToFront),
                  _toolTile(Icons.arrow_upward, editor.bringForward),
                  _toolTile(Icons.arrow_downward, editor.sendBackward),
                  _toolTile(Icons.flip_to_back, editor.sendToBack),
                  _toolTile(
                    Icons.flip,
                    () => editor.updateNode(
                      node.copyWith(flipH: !node.flipH),
                      recordUndo: true,
                      persist: true,
                    ),
                    active: node.flipH,
                  ),
                  _toolTile(
                    Icons.swap_vert,
                    () => editor.updateNode(
                      node.copyWith(flipV: !node.flipV),
                      recordUndo: true,
                      persist: true,
                    ),
                    active: node.flipV,
                  ),
                ],
              ),
            ],
          ),

        if (node.type == NodeType.frame) ...[
          FroogSection(
            title: 'Device Frame',
            children: [
              FroogDropdown<String>(
                value: DevicePresets.all.any((p) => p.name == node.name)
                    ? node.name
                    : DevicePresets.all.first.name,
                items: DevicePresets.all
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.name,
                        child: Text('${p.name} (${p.dimensionLabel})'),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val == null) return;
                  final preset =
                      DevicePresets.all.firstWhere((p) => p.name == val);
                  editor.applyDevicePresetToSelectedFrame(preset);
                },
              ),
              const SizedBox(height: 6),
              FroogToggle(
                label: 'Clip Content Inside Frame',
                value: node.clipContent,
                onChanged: (v) => editor.updateNode(
                  node.copyWith(clipContent: v),
                  recordUndo: true,
                  persist: true,
                ),
              ),
            ],
          ),
          FroogSection(
            title: 'Layout Grid',
            initiallyExpanded: node.frameGridType != FrameGridType.none,
            children: [
              FroogSegmented<FrameGridType>(
                values: FrameGridType.values,
                selected: node.frameGridType,
                onChanged: (g) => editor.updateNode(
                  node.copyWith(frameGridType: g),
                  recordUndo: true,
                  persist: true,
                ),
                itemBuilder: (g, isSel) => Text(
                  switch (g) {
                    FrameGridType.none => 'Off',
                    FrameGridType.columns => 'Cols',
                    FrameGridType.rows => 'Rows',
                    FrameGridType.square => 'Grid',
                  },
                  style: FroogTheme.uiText(
                    size: 10,
                    color: isSel ? FroogTheme.textPrimary : FroogTheme.textSecondary,
                  ),
                ),
              ),
              if (node.frameGridType != FrameGridType.none) ...[
                const SizedBox(height: 6),
                FroogSlider(
                  label: 'Count',
                  value: node.frameGridCount.toDouble(),
                  min: 2,
                  max: 24,
                  formatter: (v) => '${v.round()}',
                  onChangeStart: editor.pushUndoSnapshot,
                  onChanged: (v) => editor.updateNode(
                    node.copyWith(frameGridCount: v.round()),
                  ),
                ),
                FroogSlider(
                  label: 'Opacity',
                  value: node.frameGridOpacity * 100,
                  min: 3,
                  max: 40,
                  formatter: (v) => '${v.round()}%',
                  onChangeStart: editor.pushUndoSnapshot,
                  onChanged: (v) => editor.updateNode(
                    node.copyWith(frameGridOpacity: v / 100.0),
                  ),
                ),
              ],
            ],
          ),
        ],

        FroogSection(
          title: 'Position & Size',
          trailing: InkWell(
            onTap: () => editor.updateNode(
              node.copyWith(aspectLocked: !node.aspectLocked),
              persist: true,
            ),
            child: Icon(
              node.aspectLocked ? Icons.link : Icons.link_off,
              size: 15,
              color: node.aspectLocked ? FroogTheme.accent : FroogTheme.textMuted,
            ),
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: FroogNumberInput(
                    label: 'X',
                    value: node.x,
                    onChanged: (v) => editor.updateNode(
                      node.copyWith(x: v),
                      recordUndo: true,
                      persist: true,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FroogNumberInput(
                    label: 'Y',
                    value: node.y,
                    onChanged: (v) => editor.updateNode(
                      node.copyWith(y: v),
                      recordUndo: true,
                      persist: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: FroogNumberInput(
                    label: 'W',
                    min: 8,
                    value: node.width,
                    onChanged: (v) => editor.updateNode(
                      node.copyWith(
                        width: v,
                        height: node.aspectLocked && node.width > 0
                            ? node.height * (v / node.width)
                            : node.height,
                      ),
                      recordUndo: true,
                      persist: true,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FroogNumberInput(
                    label: 'H',
                    min: 2,
                    value: node.height,
                    onChanged: (v) => editor.updateNode(
                      node.copyWith(
                        height: v,
                        width: node.aspectLocked && node.height > 0
                            ? node.width * (v / node.height)
                            : node.width,
                      ),
                      recordUndo: true,
                      persist: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FroogSlider(
              label: 'Rotation',
              value: node.rotation,
              min: -180,
              max: 180,
              formatter: (v) => '${v.round()}°',
              onChangeStart: editor.pushUndoSnapshot,
              onChanged: (v) => editor.updateNode(node.copyWith(rotation: v)),
            ),
          ],
        ),

        if (node.type == NodeType.polygon || node.type == NodeType.star)
          FroogSection(
            title: node.type == NodeType.star ? 'Star Geometry' : 'Polygon Sides',
            children: [
              FroogSlider(
                label: node.type == NodeType.star ? 'Points' : 'Sides',
                value: node.sides.toDouble(),
                min: 3,
                max: 12,
                formatter: (v) => '${v.round()}',
                onChangeStart: editor.pushUndoSnapshot,
                onChanged: (v) =>
                    editor.updateNode(node.copyWith(sides: v.round())),
              ),
              if (node.type == NodeType.star)
                FroogSlider(
                  label: 'Inner Ratio',
                  value: node.starInnerRatio * 100,
                  min: 15,
                  max: 90,
                  formatter: (v) => '${v.round()}%',
                  onChangeStart: editor.pushUndoSnapshot,
                  onChanged: (v) => editor.updateNode(
                    node.copyWith(starInnerRatio: v / 100.0),
                  ),
                ),
            ],
          ),

        if (node.type == NodeType.rectangle ||
            node.type == NodeType.frame ||
            node.type == NodeType.image)
          FroogSection(
            title: 'Corner Radius',
            trailing: InkWell(
              onTap: () => editor.updateNode(
                node.copyWith(
                  cornerRadius: node.cornerRadius.copyWith(
                    uniform: !node.cornerRadius.uniform,
                  ),
                ),
                persist: true,
              ),
              child: Text(
                node.cornerRadius.uniform ? 'Uniform' : '4 Corners',
                style: FroogTheme.uiText(size: 10, color: FroogTheme.accent),
              ),
            ),
            children: [
              if (node.cornerRadius.uniform)
                FroogSlider(
                  label: 'Radius',
                  value: node.cornerRadius.topLeft,
                  min: 0,
                  max: 120,
                  formatter: (v) => '${v.round()}px',
                  onChangeStart: editor.pushUndoSnapshot,
                  onChanged: (v) => editor.updateNode(
                    node.copyWith(cornerRadius: CornerRadius.all(v)),
                  ),
                )
              else
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FroogNumberInput(
                            label: 'TL',
                            min: 0,
                            max: 200,
                            value: node.cornerRadius.topLeft,
                            onChanged: (v) => editor.updateNode(
                              node.copyWith(
                                cornerRadius:
                                    node.cornerRadius.copyWith(topLeft: v),
                              ),
                              recordUndo: true,
                              persist: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: FroogNumberInput(
                            label: 'TR',
                            min: 0,
                            max: 200,
                            value: node.cornerRadius.topRight,
                            onChanged: (v) => editor.updateNode(
                              node.copyWith(
                                cornerRadius:
                                    node.cornerRadius.copyWith(topRight: v),
                              ),
                              recordUndo: true,
                              persist: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: FroogNumberInput(
                            label: 'BL',
                            min: 0,
                            max: 200,
                            value: node.cornerRadius.bottomLeft,
                            onChanged: (v) => editor.updateNode(
                              node.copyWith(
                                cornerRadius:
                                    node.cornerRadius.copyWith(bottomLeft: v),
                              ),
                              recordUndo: true,
                              persist: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: FroogNumberInput(
                            label: 'BR',
                            min: 0,
                            max: 200,
                            value: node.cornerRadius.bottomRight,
                            onChanged: (v) => editor.updateNode(
                              node.copyWith(
                                cornerRadius:
                                    node.cornerRadius.copyWith(bottomRight: v),
                              ),
                              recordUndo: true,
                              persist: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),

        if (node.type == NodeType.text) _buildTextSection(editor, node),

        if (node.type == NodeType.image)
          FroogSection(
            title: 'Image Fit',
            children: [
              FroogSegmented<ImageFitMode>(
                values: ImageFitMode.values,
                selected: node.imageFit,
                onChanged: (m) => editor.updateNode(
                  node.copyWith(imageFit: m),
                  recordUndo: true,
                  persist: true,
                ),
                itemBuilder: (m, isSel) => Text(
                  m.name.toUpperCase(),
                  style: FroogTheme.uiText(
                    size: 10,
                    color: isSel ? FroogTheme.textPrimary : FroogTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),

        if (node.type == NodeType.frame)
          FroogSection(
            title: 'Export Frame',
            initiallyExpanded: false,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _exportBtn(
                      '1×',
                      () => _exportPng(context, editor, node, 1.0),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _exportBtn(
                      '2×',
                      () => _exportPng(context, editor, node, 2.0),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _exportBtn(
                      '3×',
                      () => _exportPng(context, editor, node, 3.0),
                    ),
                    const SizedBox(width: 6),
                    _actionChip(
                      'All PNG',
                      () => _exportAllPng(context, editor),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _exportBtn(
                      'SVG',
                      () => _exportSvg(context, editor, node),
                    ),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildTextSection(EditorController editor, DesignNode node) {
    final textCtrl = TextEditingController(text: node.text);
    return FroogSection(
      title: 'Typography',
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: FroogTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(FroogTheme.rSmall),
            border: Border.all(color: FroogTheme.border),
          ),
          child: TextField(
            controller: textCtrl,
            style: FroogTheme.uiText(size: 11.5),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            onSubmitted: (v) => editor.updateNode(
              node.copyWith(text: v),
              recordUndo: true,
              persist: true,
            ),
          ),
        ),
        const SizedBox(height: 6),
        FroogDropdown<String>(
          value: CdnAssetService.curatedFonts.contains(node.fontFamily)
              ? node.fontFamily
              : 'Poppins',
          items: CdnAssetService.curatedFonts
              .map((f) => DropdownMenuItem(value: f, child: Text(f)))
              .toList(),
          onChanged: (f) {
            if (f != null) {
              editor.updateNode(
                node.copyWith(fontFamily: f),
                recordUndo: true,
                persist: true,
              );
            }
          },
        ),
        const SizedBox(height: 6),
        FroogSlider(
          label: 'Size',
          value: node.fontSize,
          min: 8,
          max: 96,
          formatter: (v) => '${v.round()}px',
          onChangeStart: editor.pushUndoSnapshot,
          onChanged: (v) => editor.updateNode(node.copyWith(fontSize: v)),
        ),
        FroogSlider(
          label: 'Weight',
          value: node.fontWeight.toDouble(),
          min: 400,
          max: 800,
          formatter: (v) => '${(v / 100).round() * 100}',
          onChangeStart: editor.pushUndoSnapshot,
          onChanged: (v) => editor.updateNode(
            node.copyWith(fontWeight: (v / 100).round() * 100),
          ),
        ),
        FroogSlider(
          label: 'Line Height',
          value: node.lineHeight,
          min: 0.8,
          max: 2.5,
          formatter: (v) => v.toStringAsFixed(2),
          onChangeStart: editor.pushUndoSnapshot,
          onChanged: (v) => editor.updateNode(node.copyWith(lineHeight: v)),
        ),
        FroogSlider(
          label: 'Letter Spacing',
          value: node.letterSpacing,
          min: -2.0,
          max: 12.0,
          formatter: (v) => v.toStringAsFixed(1),
          onChangeStart: editor.pushUndoSnapshot,
          onChanged: (v) => editor.updateNode(node.copyWith(letterSpacing: v)),
        ),
        const SizedBox(height: 4),
        FroogSegmented<TextCaseMode>(
          values: TextCaseMode.values,
          selected: node.textCase,
          onChanged: (c) => editor.updateNode(
            node.copyWith(textCase: c),
            recordUndo: true,
            persist: true,
          ),
          itemBuilder: (c, isSel) => Text(
            switch (c) {
              TextCaseMode.none => '—',
              TextCaseMode.uppercase => 'AA',
              TextCaseMode.lowercase => 'aa',
              TextCaseMode.capitalize => 'Aa',
            },
            style: FroogTheme.uiText(
              size: 10,
              color: isSel ? FroogTheme.textPrimary : FroogTheme.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: FroogSegmented<NodeTextAlign>(
                values: NodeTextAlign.values,
                selected: node.textAlign,
                onChanged: (a) => editor.updateNode(
                  node.copyWith(textAlign: a),
                  recordUndo: true,
                  persist: true,
                ),
                itemBuilder: (a, isSel) => Icon(
                  switch (a) {
                    NodeTextAlign.left => Icons.format_align_left,
                    NodeTextAlign.center => Icons.format_align_center,
                    NodeTextAlign.right => Icons.format_align_right,
                  },
                  size: 14,
                  color: isSel ? FroogTheme.textPrimary : FroogTheme.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            _toolTile(
              Icons.format_underline,
              () => editor.updateNode(
                node.copyWith(underline: !node.underline),
                recordUndo: true,
                persist: true,
              ),
              active: node.underline,
            ),
            const SizedBox(width: 4),
            _toolTile(
              Icons.format_strikethrough,
              () => editor.updateNode(
                node.copyWith(strikethrough: !node.strikethrough),
                recordUndo: true,
                persist: true,
              ),
              active: node.strikethrough,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStyleTab(
    BuildContext context,
    EditorController editor,
    DesignNode node,
  ) {
    final tokens = editor.project?.colorTokens ?? const [];
    return ListView(
      children: [
        FroogSection(
          title: 'Opacity & Blend',
          children: [
            FroogSlider(
              label: 'Layer Opacity',
              value: node.opacity * 100,
              min: 0,
              max: 100,
              formatter: (v) => '${v.round()}%',
              onChangeStart: editor.pushUndoSnapshot,
              onChanged: (v) =>
                  editor.updateNode(node.copyWith(opacity: v / 100.0)),
            ),
            const SizedBox(height: 4),
            FroogDropdown<NodeBlendMode>(
              value: node.blendMode,
              items: NodeBlendMode.values
                  .map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: Text(m.name[0].toUpperCase() + m.name.substring(1)),
                    ),
                  )
                  .toList(),
              onChanged: (m) {
                if (m != null) {
                  editor.updateNode(
                    node.copyWith(blendMode: m),
                    recordUndo: true,
                    persist: true,
                  );
                }
              },
            ),
          ],
        ),
        FroogSection(
          title: node.type == NodeType.icon ? 'Icon Tint' : 'Fill & Tokens',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => editor.addColorToken(node.fill.color),
                child: const Icon(Icons.bookmark_add_outlined, size: 15, color: FroogTheme.accent),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => editor.updateNode(
                  node.copyWith(
                    fill: node.fill.copyWith(enabled: !node.fill.enabled),
                  ),
                  recordUndo: true,
                  persist: true,
                ),
                child: Icon(
                  node.fill.enabled
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 15,
                  color: FroogTheme.textMuted,
                ),
              ),
            ],
          ),
          children: [
            FroogColorRow(
              label: node.fill.type.name,
              argbColor: node.fill.color,
              onTap: () async {
                final next = await showFroogFillPicker(
                  context,
                  initial: node.fill,
                  allowGradients:
                      node.type != NodeType.text && node.type != NodeType.icon,
                );
                if (next != null) {
                  editor.updateNode(
                    node.copyWith(fill: next),
                    recordUndo: true,
                    persist: true,
                  );
                }
              },
            ),
            if (tokens.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: tokens.map((c) {
                  return GestureDetector(
                    onTap: () => editor.updateNode(
                      node.copyWith(
                        fill: node.fill.copyWith(
                          type: FillType.solid,
                          color: c,
                          enabled: true,
                        ),
                      ),
                      recordUndo: true,
                      persist: true,
                    ),
                    onLongPress: () => editor.removeColorToken(c),
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Color(c),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: Colors.white24, width: 0.75),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
        FroogSection(
          title: 'Border / Stroke',
          trailing: InkWell(
            onTap: () => editor.updateNode(
              node.copyWith(
                stroke: node.stroke.copyWith(enabled: !node.stroke.enabled),
              ),
              recordUndo: true,
              persist: true,
            ),
            child: Icon(
              node.stroke.enabled ? Icons.check_box : Icons.check_box_outline_blank,
              size: 15,
              color: node.stroke.enabled ? FroogTheme.accent : FroogTheme.textMuted,
            ),
          ),
          children: [
            FroogColorRow(
              label: 'Stroke',
              argbColor: node.stroke.color,
              onTap: () async {
                final picked = await showFroogFillPicker(
                  context,
                  initial: FillStyle(color: node.stroke.color),
                  allowGradients: false,
                );
                if (picked != null) {
                  editor.updateNode(
                    node.copyWith(
                      stroke: node.stroke.copyWith(
                        color: picked.color,
                        enabled: true,
                      ),
                    ),
                    recordUndo: true,
                    persist: true,
                  );
                }
              },
            ),
            const SizedBox(height: 6),
            FroogSlider(
              label: 'Width',
              value: node.stroke.width,
              min: 0.5,
              max: 24,
              formatter: (v) => '${v.toStringAsFixed(1)}px',
              onChangeStart: editor.pushUndoSnapshot,
              onChanged: (v) => editor.updateNode(
                node.copyWith(
                  stroke: node.stroke.copyWith(width: v, enabled: true),
                ),
              ),
            ),
            const SizedBox(height: 4),
            FroogSegmented<StrokeStyleType>(
              values: StrokeStyleType.values,
              selected: node.stroke.styleType,
              onChanged: (t) => editor.updateNode(
                node.copyWith(
                  stroke: node.stroke.copyWith(styleType: t, enabled: true),
                ),
                recordUndo: true,
                persist: true,
              ),
              itemBuilder: (t, isSel) => Text(
                t == StrokeStyleType.solid ? 'Solid' : 'Dashed',
                style: FroogTheme.uiText(
                  size: 10.5,
                  color: isSel ? FroogTheme.textPrimary : FroogTheme.textSecondary,
                ),
              ),
            ),
            if (node.type == NodeType.rectangle || node.type == NodeType.frame) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _sideChip('T', node.stroke.sideTop, () => editor.updateNode(node.copyWith(stroke: node.stroke.copyWith(sideTop: !node.stroke.sideTop, enabled: true)), recordUndo: true, persist: true)),
                  _sideChip('R', node.stroke.sideRight, () => editor.updateNode(node.copyWith(stroke: node.stroke.copyWith(sideRight: !node.stroke.sideRight, enabled: true)), recordUndo: true, persist: true)),
                  _sideChip('B', node.stroke.sideBottom, () => editor.updateNode(node.copyWith(stroke: node.stroke.copyWith(sideBottom: !node.stroke.sideBottom, enabled: true)), recordUndo: true, persist: true)),
                  _sideChip('L', node.stroke.sideLeft, () => editor.updateNode(node.copyWith(stroke: node.stroke.copyWith(sideLeft: !node.stroke.sideLeft, enabled: true)), recordUndo: true, persist: true)),
                ],
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _sideChip(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Container(
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? FroogTheme.accentSoft : FroogTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: active ? FroogTheme.accent : FroogTheme.border,
                width: 0.7,
              ),
            ),
            child: Text(
              label,
              style: FroogTheme.uiText(
                size: 10,
                weight: FontWeight.w600,
                color: active ? FroogTheme.accent : FroogTheme.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEffectsTab(
    BuildContext context,
    EditorController editor,
    DesignNode node,
  ) {
    final shadowMode = node.shadow.isInner
        ? 2
        : (node.shadow.isGlow ? 1 : 0);

    return ListView(
      children: [
        FroogSection(
          title: 'Shadow & Glow',
          trailing: InkWell(
            onTap: () => editor.updateNode(
              node.copyWith(
                shadow: node.shadow.copyWith(enabled: !node.shadow.enabled),
              ),
              recordUndo: true,
              persist: true,
            ),
            child: Icon(
              node.shadow.enabled ? Icons.check_box : Icons.check_box_outline_blank,
              size: 15,
              color: node.shadow.enabled ? FroogTheme.accent : FroogTheme.textMuted,
            ),
          ),
          children: [
            FroogSegmented<int>(
              values: const [0, 1, 2],
              selected: shadowMode,
              onChanged: (mode) => editor.updateNode(
                node.copyWith(
                  shadow: node.shadow.copyWith(
                    enabled: true,
                    isGlow: mode == 1,
                    isInner: mode == 2,
                    offsetX: mode == 1 ? 0 : node.shadow.offsetX,
                    offsetY: mode == 1 ? 0 : (node.shadow.offsetY == 0 ? 6 : node.shadow.offsetY),
                  ),
                ),
                recordUndo: true,
                persist: true,
              ),
              itemBuilder: (mode, isSel) => Text(
                switch (mode) {
                  0 => 'Drop',
                  1 => 'Glow',
                  _ => 'Inner',
                },
                style: FroogTheme.uiText(
                  size: 10.5,
                  color: isSel ? FroogTheme.textPrimary : FroogTheme.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 6),
            FroogColorRow(
              label: 'Color',
              argbColor: node.shadow.color,
              onTap: () async {
                final picked = await showFroogFillPicker(
                  context,
                  initial: FillStyle(color: node.shadow.color),
                  allowGradients: false,
                );
                if (picked != null) {
                  editor.updateNode(
                    node.copyWith(
                      shadow: node.shadow.copyWith(
                        color: picked.color,
                        enabled: true,
                      ),
                    ),
                    recordUndo: true,
                    persist: true,
                  );
                }
              },
            ),
            const SizedBox(height: 6),
            FroogSlider(
              label: 'Blur',
              value: node.shadow.blur,
              min: 0,
              max: 64,
              formatter: (v) => '${v.round()}px',
              onChangeStart: editor.pushUndoSnapshot,
              onChanged: (v) => editor.updateNode(
                node.copyWith(
                  shadow: node.shadow.copyWith(blur: v, enabled: true),
                ),
              ),
            ),
            if (shadowMode != 1) ...[
              FroogSlider(
                label: 'Offset X',
                value: node.shadow.offsetX,
                min: -32,
                max: 32,
                formatter: (v) => '${v.round()}px',
                onChangeStart: editor.pushUndoSnapshot,
                onChanged: (v) => editor.updateNode(
                  node.copyWith(shadow: node.shadow.copyWith(offsetX: v)),
                ),
              ),
              FroogSlider(
                label: 'Offset Y',
                value: node.shadow.offsetY,
                min: -32,
                max: 32,
                formatter: (v) => '${v.round()}px',
                onChangeStart: editor.pushUndoSnapshot,
                onChanged: (v) => editor.updateNode(
                  node.copyWith(shadow: node.shadow.copyWith(offsetY: v)),
                ),
              ),
            ],
          ],
        ),
        FroogSection(
          title: 'Blur Effects',
          children: [
            FroogSlider(
              label: 'Layer Blur',
              value: node.layerBlur,
              min: 0,
              max: 24,
              formatter: (v) => '${v.toStringAsFixed(1)}px',
              onChangeStart: editor.pushUndoSnapshot,
              onChanged: (v) => editor.updateNode(node.copyWith(layerBlur: v)),
            ),
            if (node.type == NodeType.rectangle)
              FroogSlider(
                label: 'Background Blur (Glass)',
                value: node.backgroundBlur,
                min: 0,
                max: 24,
                formatter: (v) => '${v.toStringAsFixed(1)}px',
                onChangeStart: editor.pushUndoSnapshot,
                onChanged: (v) =>
                    editor.updateNode(node.copyWith(backgroundBlur: v)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _toolTile(IconData icon, VoidCallback onTap, {bool active = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Container(
        width: 34,
        height: 28,
        decoration: BoxDecoration(
          color: active ? FroogTheme.accentSoft : FroogTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: active ? FroogTheme.accent : FroogTheme.border,
            width: 0.7,
          ),
        ),
        child: Icon(
          icon,
          size: 14.5,
          color: active ? FroogTheme.accent : FroogTheme.textSecondary,
        ),
      ),
    );
  }

  Widget _exportBtn(String label, VoidCallback onTap) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: FroogTheme.border),
        padding: const EdgeInsets.symmetric(vertical: 6),
        minimumSize: const Size(0, 30),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FroogTheme.rSmall),
        ),
      ),
      onPressed: onTap,
      child: Text(label, style: FroogTheme.uiText(size: 10.5)),
    );
  }

  Future<void> _exportPng(
    BuildContext context,
    EditorController editor,
    DesignNode frame,
    double ratio,
  ) async {
    try {
      final file = await ExportService.exportFrameToPng(
        frame: frame,
        allNodes: editor.nodes,
        imageCache: editor.imageCache,
        pixelRatio: ratio,
        transparentBackground: _transparentExport,
      );
      await ExportService.shareFile(file, '${frame.name} PNG');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PNG export failed: $e')),
      );
    }
  }

  Future<void> _exportSvg(
    BuildContext context,
    EditorController editor,
    DesignNode frame,
  ) async {
    try {
      final file = await ExportService.exportFrameToSvg(
        frame: frame,
        allNodes: editor.nodes,
        transparentBackground: _transparentExport,
      );
      await ExportService.shareFile(file, '${frame.name} SVG');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('SVG export failed: $e')),
      );
    }
  }

  Future<void> _exportAllPng(BuildContext context, EditorController editor) async {
    final page = editor.activePage;
    if (page == null) return;
    try {
      final files = await ExportService.exportAllFramesPng(
        page: page,
        imageCache: editor.imageCache,
        pixelRatio: 2.0,
        transparentBackground: _transparentExport,
      );
      if (files.isNotEmpty) {
        await ExportService.shareFiles(files, '${page.name} Frames');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Batch export failed: $e')),
        );
      }
    }
  }

  // ignore: unused_element
  Widget _buildCodeInspectBox(BuildContext context, DesignNode node) {
    final code = _codeFlutter
        ? CodeInspectService.toFlutter(node)
        : CodeInspectService.toCss(node);
    return FroogSection(
      title: 'Code Inspect',
      children: [
        Row(
          children: [
            _actionChip('CSS', () => setState(() => _codeFlutter = false)),
            const SizedBox(width: 6),
            _actionChip('Flutter', () => setState(() => _codeFlutter = true)),
            const Spacer(),
            _actionChip('Copy', () {
              Clipboard.setData(ClipboardData(text: code));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Code copied to clipboard'),
                  duration: Duration(seconds: 1),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: FroogTheme.canvasBg,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: FroogTheme.borderSubtle),
          ),
          child: SelectableText(
            code,
            style: FroogTheme.uiText(
              size: 9.5,
              color: FroogTheme.textSecondary,
            ).copyWith(fontFamily: 'monospace'),
          ),
        ),
      ],
    );
  }
}
