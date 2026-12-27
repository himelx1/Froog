import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/editor_controller.dart';
import '../theme/froog_theme.dart';
import '../widgets/canvas/froog_canvas.dart';
import '../widgets/chrome/bottom_bar.dart';
import '../widgets/chrome/top_bar.dart';
import '../widgets/panels/assets_sheet.dart';
import '../widgets/panels/inspector_sheet.dart';
import '../widgets/panels/layers_sheet.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final GlobalKey _canvasKey = GlobalKey();

  void _fitCanvas() {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      context.read<EditorController>().fitToViewport(box.size);
    }
  }

  @override
  Widget build(BuildContext context) {
    final openPanel = context.select<EditorController, OpenPanel>((e) => e.openPanel);

    return Scaffold(
      backgroundColor: FroogTheme.canvasVoid,
      body: SafeArea(
        child: Column(
          children: [
            FroogTopBar(onFitCanvas: _fitCanvas),
            Expanded(
              key: _canvasKey,
              child: const FroogCanvas(),
            ),
            if (openPanel == OpenPanel.layers) const LayersSheet(),
            if (openPanel == OpenPanel.inspector) const InspectorSheet(),
            if (openPanel == OpenPanel.assets) const AssetsSheet(),
            FroogBottomBar(onFitCanvas: _fitCanvas),
          ],
        ),
      ),
    );
  }
}
