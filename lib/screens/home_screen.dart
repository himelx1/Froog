import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/project_model.dart';
import '../services/project_storage_service.dart';
import '../state/editor_controller.dart';
import '../theme/froog_theme.dart';
import 'editor_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<FroogProject> _projects = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    final list = await ProjectStorageService.listProjects();
    if (!mounted) return;
    setState(() {
      _projects = list;
      _loading = false;
    });
  }

  Future<void> _createProject() async {
    final ctrl = TextEditingController(text: 'Design ${_projects.length + 1}');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'New Blank Project',
          style: FroogTheme.uiText(size: 13.5, weight: FontWeight.w600),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: FroogTheme.uiText(size: 12),
          decoration: const InputDecoration(
            isDense: true,
            hintText: 'Project name',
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
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name == null || !mounted) return;
    final editor = context.read<EditorController>();
    await editor.createNewProject(name);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditorScreen()),
    );
    _loadProjects();
  }

  Future<void> _importJsonDialog() async {
    final ctrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Import Project JSON',
          style: FroogTheme.uiText(size: 13.5, weight: FontWeight.w600),
        ),
        content: SizedBox(
          width: 300,
          child: TextField(
            controller: ctrl,
            maxLines: 6,
            style: FroogTheme.uiText(size: 11),
            decoration: const InputDecoration(
              hintText: 'Paste .froog.json content here...',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: FroogTheme.accent),
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (raw == null || raw.trim().isEmpty || !mounted) return;
    try {
      await context.read<EditorController>().importProjectJson(raw);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const EditorScreen()),
      );
      _loadProjects();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid JSON: $e')),
      );
    }
  }

  Future<void> _openProject(FroogProject p) async {
    context.read<EditorController>().openProject(p);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditorScreen()),
    );
    _loadProjects();
  }

  Future<void> _deleteProject(FroogProject p) async {
    await ProjectStorageService.deleteProject(p.id);
    _loadProjects();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FroogTheme.canvasVoid,
      appBar: AppBar(
        backgroundColor: FroogTheme.surface,
        elevation: 0,
        toolbarHeight: 48,
        title: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: FroogTheme.accent,
                borderRadius: BorderRadius.circular(5),
              ),
              alignment: Alignment.center,
              child: Text(
                'F',
                style: FroogTheme.uiText(size: 13, weight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Froog',
              style: FroogTheme.uiText(size: 14, weight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Import JSON',
            icon: const Icon(Icons.file_upload_outlined, size: 19),
            onPressed: _importJsonDialog,
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined, size: 19),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: FroogTheme.border),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: FroogTheme.accent,
        foregroundColor: FroogTheme.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        tooltip: 'New Blank Project',
        onPressed: _createProject,
        child: const Icon(Icons.add, size: 22),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: FroogTheme.accent),
            )
          : _projects.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.crop_free,
                        size: 38,
                        color: FroogTheme.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No projects',
                        style: FroogTheme.uiText(
                          size: 13,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: _projects.length,
                  itemBuilder: (ctx, i) {
                    final p = _projects[i];
                    final pageCount = p.pages.length;
                    final layerCount =
                        p.pages.fold<int>(0, (sum, pg) => sum + pg.nodes.length);
                    return InkWell(
                      borderRadius: BorderRadius.circular(FroogTheme.rMedium),
                      onTap: () => _openProject(p),
                      child: Container(
                        decoration: BoxDecoration(
                          color: FroogTheme.surface,
                          borderRadius: BorderRadius.circular(FroogTheme.rMedium),
                          border: Border.all(color: FroogTheme.border, width: 1),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Color(0xFF232326),
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(FroogTheme.rMedium - 1),
                                  ),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.crop_free,
                                    size: 28,
                                    color: FroogTheme.textMuted,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: FroogTheme.uiText(
                                            size: 11.5,
                                            weight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          '$pageCount pg · $layerCount layers',
                                          style: FroogTheme.uiText(
                                            size: 9.5,
                                            color: FroogTheme.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 26,
                                      minHeight: 26,
                                    ),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 15,
                                      color: FroogTheme.textMuted,
                                    ),
                                    onPressed: () => _deleteProject(p),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
