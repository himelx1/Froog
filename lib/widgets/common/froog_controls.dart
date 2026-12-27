import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/froog_theme.dart';

/// Collapsible Figma-style inspector section header + body.
class FroogSection extends StatefulWidget {
  final String title;
  final Widget? trailing;
  final List<Widget> children;
  final bool initiallyExpanded;

  const FroogSection({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.initiallyExpanded = true,
  });

  @override
  State<FroogSection> createState() => _FroogSectionState();
}

class _FroogSectionState extends State<FroogSection> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: FroogTheme.borderSubtle, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_down
                        : Icons.keyboard_arrow_right,
                    size: 16,
                    color: FroogTheme.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: FroogTheme.uiText(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: FroogTheme.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.trailing != null) widget.trailing!,
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: widget.children,
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact inline numeric input with leading label (e.g. X, Y, W, H, R).
class FroogNumberInput extends StatefulWidget {
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final String? suffix;
  final double min;
  final double max;

  const FroogNumberInput({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.suffix,
    this.min = -9999,
    this.max = 9999,
  });

  @override
  State<FroogNumberInput> createState() => _FroogNumberInputState();
}

class _FroogNumberInputState extends State<FroogNumberInput> {
  late TextEditingController _ctrl;
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _fmt(widget.value));
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(covariant FroogNumberInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus && (oldWidget.value - widget.value).abs() > 0.01) {
      _ctrl.text = _fmt(widget.value);
    }
  }

  String _fmt(double v) =>
      (v - v.round()).abs() < 0.05 ? v.round().toString() : v.toStringAsFixed(1);

  void _commit() {
    final parsed = double.tryParse(_ctrl.text.trim());
    if (parsed != null) {
      widget.onChanged(parsed.clamp(widget.min, widget.max));
    } else {
      _ctrl.text = _fmt(widget.value);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: FroogTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(FroogTheme.rSmall),
        border: Border.all(
          color: _focus.hasFocus ? FroogTheme.accent : FroogTheme.border,
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          Text(
            widget.label,
            style: FroogTheme.uiText(
              size: 10.5,
              weight: FontWeight.w500,
              color: FroogTheme.textMuted,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              controller: _ctrl,
              focusNode: _focus,
              style: FroogTheme.numText(size: 11),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true, signed: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d*')),
              ],
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onSubmitted: (_) => _commit(),
            ),
          ),
          if (widget.suffix != null)
            Text(
              widget.suffix!,
              style: FroogTheme.uiText(size: 10, color: FroogTheme.textMuted),
            ),
        ],
      ),
    );
  }
}

/// Compact slider row with label + live tabular readout.
class FroogSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final String Function(double)? formatter;
  final ValueChanged<double> onChanged;
  final VoidCallback? onChangeStart;

  const FroogSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.formatter,
    this.onChangeStart,
  });

  @override
  Widget build(BuildContext context) {
    final text = formatter != null
        ? formatter!(value)
        : value.toStringAsFixed(value.abs() < 10 ? 1 : 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: FroogTheme.uiText(size: 11, color: FroogTheme.textSecondary),
            ),
            Text(text, style: FroogTheme.numText(size: 11)),
          ],
        ),
        SizedBox(
          height: 24,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2.5,
              activeTrackColor: FroogTheme.accent,
              inactiveTrackColor: FroogTheme.surfaceElevated,
              thumbColor: FroogTheme.textPrimary,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChangeStart: (_) => onChangeStart?.call(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact segmented selector row.
class FroogSegmented<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final Widget Function(T value, bool isSelected) itemBuilder;
  final ValueChanged<T> onChanged;

  const FroogSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.itemBuilder,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: FroogTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(FroogTheme.rSmall),
        border: Border.all(color: FroogTheme.border, width: 1),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        children: values.map((v) {
          final isSel = v == selected;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(3),
              onTap: () => onChanged(v),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSel ? FroogTheme.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: itemBuilder(v, isSel),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Compact toggle switch row.
class FroogToggle extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const FroogToggle({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: FroogTheme.uiText(size: 11.5, color: FroogTheme.textSecondary),
          ),
          Transform.scale(
            scale: 0.72,
            alignment: Alignment.centerRight,
            child: Switch(
              value: value,
              activeColor: FroogTheme.textPrimary,
              activeTrackColor: FroogTheme.accent,
              inactiveThumbColor: FroogTheme.textMuted,
              inactiveTrackColor: FroogTheme.surfaceElevated,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact dark dropdown.
class FroogDropdown<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const FroogDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: FroogTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(FroogTheme.rSmall),
        border: Border.all(color: FroogTheme.border, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: FroogTheme.surface,
          iconEnabledColor: FroogTheme.textMuted,
          iconSize: 16,
          style: FroogTheme.uiText(size: 11.5),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// Compact Figma-style search box.
class FroogSearchBox extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;

  const FroogSearchBox({
    super.key,
    required this.controller,
    required this.hint,
    this.onSubmitted,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: FroogTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(FroogTheme.rSmall),
        border: Border.all(color: FroogTheme.border, width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          const Icon(Icons.search, size: 15, color: FroogTheme.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              controller: controller,
              style: FroogTheme.uiText(size: 11.5),
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                hintStyle:
                    FroogTheme.uiText(size: 11.5, color: FroogTheme.textMuted),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
            ),
          ),
          if (onClear != null)
            GestureDetector(
              onTap: onClear,
              child: const Icon(Icons.close, size: 14, color: FroogTheme.textMuted),
            ),
        ],
      ),
    );
  }
}

/// Compact color swatch button displaying hex code + opacity.
class FroogColorRow extends StatelessWidget {
  final String label;
  final int argbColor;
  final VoidCallback onTap;
  final Widget? trailing;

  const FroogColorRow({
    super.key,
    required this.label,
    required this.argbColor,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final hex = '#${(argbColor & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    return InkWell(
      borderRadius: BorderRadius.circular(FroogTheme.rSmall),
      onTap: onTap,
      child: Container(
        height: 28,
        decoration: BoxDecoration(
          color: FroogTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(FroogTheme.rSmall),
          border: Border.all(color: FroogTheme.border, width: 1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: Color(argbColor),
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: Colors.white24, width: 0.75),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hex,
                style: FroogTheme.numText(size: 11),
              ),
            ),
            Text(
              label,
              style: FroogTheme.uiText(size: 10, color: FroogTheme.textMuted),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 4),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
