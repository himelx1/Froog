import 'package:flutter/material.dart';
import '../../models/design_node.dart';
import '../../theme/froog_theme.dart';
import '../common/froog_controls.dart';

Future<FillStyle?> showFroogFillPicker(
  BuildContext context, {
  required FillStyle initial,
  bool allowGradients = true,
}) {
  return showDialog<FillStyle>(
    context: context,
    builder: (ctx) => _FroogFillPickerDialog(
      initial: initial,
      allowGradients: allowGradients,
    ),
  );
}

class _FroogFillPickerDialog extends StatefulWidget {
  final FillStyle initial;
  final bool allowGradients;

  const _FroogFillPickerDialog({
    required this.initial,
    required this.allowGradients,
  });

  @override
  State<_FroogFillPickerDialog> createState() => _FroogFillPickerDialogState();
}

class _FroogFillPickerDialogState extends State<_FroogFillPickerDialog> {
  static const List<int> _swatches = [
    0xFFFFFFFF, 0xFFE5E5E5, 0xFF9E9E9E, 0xFF444444, 0xFF2C2C2C, 0xFF141416,
    0xFF0D99FF, 0xFF3B82F6, 0xFF6366F1, 0xFF8B5CF6, 0xFFEC4899, 0xFFF24822,
    0xFFF97316, 0xFFFFCD29, 0xFF14AE5C, 0xFF10B981, 0xFF06B6D4, 0xFF000000,
  ];

  late FillType _type;
  late HSVColor _startHsv;
  late HSVColor _endHsv;
  late double _angle;
  bool _editingEnd = false;
  final TextEditingController _hexCtrl = TextEditingController();

  HSVColor get _activeHsv => _editingEnd ? _endHsv : _startHsv;

  @override
  void initState() {
    super.initState();
    _type = widget.allowGradients ? widget.initial.type : FillType.solid;
    _startHsv = HSVColor.fromColor(Color(widget.initial.color));
    _endHsv = HSVColor.fromColor(Color(widget.initial.gradientEndColor));
    _angle = widget.initial.gradientAngleDeg;
    _syncHex();
  }

  void _syncHex() {
    final c = _activeHsv.toColor().value & 0xFFFFFF;
    _hexCtrl.text = c.toRadixString(16).padLeft(6, '0').toUpperCase();
  }

  void _setActiveHsv(HSVColor hsv) {
    setState(() {
      if (_editingEnd) {
        _endHsv = hsv;
      } else {
        _startHsv = hsv;
      }
      _syncHex();
    });
  }

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      widget.allowGradients ? 'Fill & Gradient' : 'Color Picker',
                      style: FroogTheme.uiText(size: 13, weight: FontWeight.w600),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (widget.allowGradients) ...[
                  FroogSegmented<FillType>(
                    values: FillType.values,
                    selected: _type,
                    onChanged: (t) => setState(() {
                      _type = t;
                      if (t == FillType.solid) _editingEnd = false;
                    }),
                    itemBuilder: (t, isSel) => Text(
                      switch (t) {
                        FillType.solid => 'Solid',
                        FillType.linearGradient => 'Linear',
                        FillType.radialGradient => 'Radial',
                      },
                      style: FroogTheme.uiText(
                        size: 10.5,
                        weight: FontWeight.w500,
                        color: isSel
                            ? FroogTheme.textPrimary
                            : FroogTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                // Preview bar
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(FroogTheme.rSmall),
                    border: Border.all(color: FroogTheme.border),
                    color: _type == FillType.solid ? _startHsv.toColor() : null,
                    gradient: _type == FillType.linearGradient
                        ? LinearGradient(
                            colors: [_startHsv.toColor(), _endHsv.toColor()],
                          )
                        : _type == FillType.radialGradient
                            ? RadialGradient(
                                colors: [_startHsv.toColor(), _endHsv.toColor()],
                              )
                            : null,
                  ),
                ),
                if (_type != FillType.solid) ...[
                  const SizedBox(height: 8),
                  FroogSegmented<bool>(
                    values: const [false, true],
                    selected: _editingEnd,
                    onChanged: (val) => setState(() {
                      _editingEnd = val;
                      _syncHex();
                    }),
                    itemBuilder: (isEnd, isSel) => Text(
                      isEnd ? 'End Stop' : 'Start Stop',
                      style: FroogTheme.uiText(
                        size: 10.5,
                        color: isSel
                            ? FroogTheme.textPrimary
                            : FroogTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                FroogSlider(
                  label: 'Hue',
                  value: _activeHsv.hue,
                  min: 0,
                  max: 360,
                  formatter: (v) => '${v.round()}°',
                  onChanged: (v) => _setActiveHsv(_activeHsv.withHue(v)),
                ),
                FroogSlider(
                  label: 'Saturation',
                  value: _activeHsv.saturation * 100,
                  min: 0,
                  max: 100,
                  formatter: (v) => '${v.round()}%',
                  onChanged: (v) => _setActiveHsv(_activeHsv.withSaturation(v / 100)),
                ),
                FroogSlider(
                  label: 'Brightness',
                  value: _activeHsv.value * 100,
                  min: 0,
                  max: 100,
                  formatter: (v) => '${v.round()}%',
                  onChanged: (v) => _setActiveHsv(_activeHsv.withValue(v / 100)),
                ),
                FroogSlider(
                  label: 'Alpha',
                  value: _activeHsv.alpha * 100,
                  min: 0,
                  max: 100,
                  formatter: (v) => '${v.round()}%',
                  onChanged: (v) => _setActiveHsv(_activeHsv.withAlpha(v / 100)),
                ),
                if (_type == FillType.linearGradient)
                  FroogSlider(
                    label: 'Angle',
                    value: _angle,
                    min: 0,
                    max: 360,
                    formatter: (v) => '${v.round()}°',
                    onChanged: (v) => setState(() => _angle = v),
                  ),
                const SizedBox(height: 8),
                // Hex field
                Container(
                  height: 30,
                  decoration: BoxDecoration(
                    color: FroogTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(FroogTheme.rSmall),
                    border: Border.all(color: FroogTheme.border),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      Text('#', style: FroogTheme.numText(color: FroogTheme.textMuted)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: TextField(
                          controller: _hexCtrl,
                          style: FroogTheme.numText(size: 11.5),
                          decoration: const InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onSubmitted: (val) {
                            final clean = val.replaceAll('#', '').trim();
                            if (clean.length == 6) {
                              final parsed = int.tryParse('FF$clean', radix: 16);
                              if (parsed != null) {
                                _setActiveHsv(
                                  HSVColor.fromColor(Color(parsed))
                                      .withAlpha(_activeHsv.alpha),
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _swatches.map((hex) {
                    return GestureDetector(
                      onTap: () => _setActiveHsv(
                        HSVColor.fromColor(Color(hex)).withAlpha(_activeHsv.alpha),
                      ),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Color(hex),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.white24, width: 0.75),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: FroogTheme.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(FroogTheme.rMedium),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Cancel',
                          style: FroogTheme.uiText(
                            size: 12,
                            color: FroogTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: FroogTheme.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(FroogTheme.rMedium),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onPressed: () {
                          Navigator.pop(
                            context,
                            widget.initial.copyWith(
                              type: _type,
                              color: _startHsv.toColor().value,
                              gradientEndColor: _endHsv.toColor().value,
                              gradientAngleDeg: _angle,
                              enabled: true,
                            ),
                          );
                        },
                        child: Text(
                          'Apply',
                          style: FroogTheme.uiText(
                            size: 12,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
