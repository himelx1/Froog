import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/toolbar_settings.dart';
import '../services/cdn_asset_service.dart';
import '../state/settings_controller.dart';
import '../theme/froog_theme.dart';
import '../widgets/common/froog_controls.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _cachedIcons = 0;

  @override
  void initState() {
    super.initState();
    _refreshCacheCount();
  }

  Future<void> _refreshCacheCount() async {
    final count = await CdnAssetService.cachedIconCount();
    if (mounted) setState(() => _cachedIcons = count);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<SettingsController>();
    final s = ctrl.settings;

    return Scaffold(
      backgroundColor: FroogTheme.canvasVoid,
      appBar: AppBar(
        backgroundColor: FroogTheme.surface,
        elevation: 0,
        toolbarHeight: 46,
        title: Text(
          'Workspace Settings',
          style: FroogTheme.uiText(size: 13.5, weight: FontWeight.w600),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: FroogTheme.border),
        ),
      ),
      body: ListView(
        children: [
          FroogSection(
            title: 'Tool Position (Top vs Bottom Bar)',
            children: [
              _barPicker(
                'Undo / Redo',
                s.undoRedoBar,
                (v) => ctrl.update(s.copyWith(undoRedoBar: v)),
              ),
              const SizedBox(height: 8),
              _barPicker(
                'Creation Tools (Frame, Shapes, Text)',
                s.creationToolsBar,
                (v) => ctrl.update(s.copyWith(creationToolsBar: v)),
              ),
              const SizedBox(height: 8),
              _barPicker(
                'Layers & Style Panels',
                s.layersInspectBar,
                (v) => ctrl.update(s.copyWith(layersInspectBar: v)),
              ),
              const SizedBox(height: 8),
              _barPicker(
                'Zoom Readout / Fit Button',
                s.zoomBar,
                (v) => ctrl.update(s.copyWith(zoomBar: v)),
              ),
            ],
          ),
          FroogSection(
            title: 'Canvas Guides',
            children: [
              FroogToggle(
                label: 'Show Dot Grid',
                value: s.showGrid,
                onChanged: (v) => ctrl.update(s.copyWith(showGrid: v)),
              ),
              FroogToggle(
                label: 'Snap to Grid',
                value: s.snapToGrid,
                onChanged: (v) => ctrl.update(s.copyWith(snapToGrid: v)),
              ),
              FroogSlider(
                label: 'Grid Size',
                value: s.gridSize,
                min: 4,
                max: 32,
                formatter: (v) => '${v.round()}px',
                onChanged: (v) =>
                    ctrl.update(s.copyWith(gridSize: v.roundToDouble())),
              ),
              FroogToggle(
                label: 'Show Safe Area Guides',
                value: s.showSafeArea,
                onChanged: (v) => ctrl.update(s.copyWith(showSafeArea: v)),
              ),
            ],
          ),
          FroogSection(
            title: 'CDN Asset Cache',
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Cached open-source icons: $_cachedIcons',
                    style: FroogTheme.uiText(
                      size: 11.5,
                      color: FroogTheme.textSecondary,
                    ),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: FroogTheme.border),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: const Size(0, 28),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(FroogTheme.rSmall),
                      ),
                    ),
                    onPressed: () async {
                      final removed = await CdnAssetService.clearCache();
                      await _refreshCacheCount();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Cleared $removed cached icons.')),
                      );
                    },
                    child: Text(
                      'Clear Cache',
                      style: FroogTheme.uiText(size: 11),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: FroogTheme.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(FroogTheme.rMedium),
                ),
              ),
              onPressed: ctrl.resetToDefaults,
              child: Text(
                'Reset Toolbars to Default',
                style: FroogTheme.uiText(
                  size: 12,
                  color: FroogTheme.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barPicker(
    String label,
    BarLocation current,
    ValueChanged<BarLocation> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: FroogTheme.uiText(size: 11, color: FroogTheme.textSecondary),
        ),
        const SizedBox(height: 4),
        FroogSegmented<BarLocation>(
          values: BarLocation.values,
          selected: current,
          onChanged: onChanged,
          itemBuilder: (loc, isSel) => Text(
            loc == BarLocation.top ? 'Top Bar' : 'Bottom Bar',
            style: FroogTheme.uiText(
              size: 10.5,
              weight: isSel ? FontWeight.w600 : FontWeight.w400,
              color: isSel ? FroogTheme.textPrimary : FroogTheme.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
