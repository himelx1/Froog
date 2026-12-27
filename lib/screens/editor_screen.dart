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

class _EditorScreenState extends State<EditorScreen> with WidgetsBindingObserver {
  final GlobalKey _canvasKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      context.read<EditorController>().saveProject();
    }
  }

  void _fitCanvas() {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      context.read<EditorController>().fitToViewport(box.size);
    }
  }

  @override
  Widget build(BuildContext context) {
    final openPanel =
        context.select<EditorController, OpenPanel>((e) => e.openPanel);

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          context.read<EditorController>().saveProject();
        }
      },
      child: Scaffold(
        backgroundColor: FroogTheme.canvasVoid,
        body: SafeArea(
          child: Stack(
            children: [
              // 100% Full-bleed infinite canvas
              Positioned.fill(
                key: _canvasKey,
                child: const FroogCanvas(),
              ),

              // Floating top pill islands
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: FroogTopBar(onFitCanvas: _fitCanvas),
              ),

              // Floating reveal-on-demand panels hovering above bottom dock
              if (openPanel != OpenPanel.none)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 64,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: FroogTheme.border, width: 1),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x99000000),
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: switch (openPanel) {
                        OpenPanel.layers => const LayersSheet(),
                        OpenPanel.inspector => const InspectorSheet(),
                        OpenPanel.assets => const AssetsSheet(),
                        OpenPanel.none => const SizedBox.shrink(),
                      },
                    ),
                  ),
                ),

              // Floating centered icon-only bottom dock
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: FroogBottomBar(onFitCanvas: _fitCanvas),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
