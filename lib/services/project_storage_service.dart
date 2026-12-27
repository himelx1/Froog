import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/project_model.dart';

class ProjectStorageService {
  ProjectStorageService._();

  static Future<Directory> _projectsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/froog_projects');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<void> saveProject(FroogProject project) async {
    final dir = await _projectsDir();
    final file = File('${dir.path}/${project.id}.json');
    await file.writeAsString(jsonEncode(project.toJson()));
  }

  static Future<List<FroogProject>> listProjects() async {
    final dir = await _projectsDir();
    final entities = await dir.list().toList();
    final projects = <FroogProject>[];
    for (final entity in entities) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final raw = await entity.readAsString();
          final json = jsonDecode(raw) as Map<String, dynamic>;
          projects.add(FroogProject.fromJson(json));
        } catch (_) {
          // Ignore corrupted project files gracefully.
        }
      }
    }
    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  static Future<void> deleteProject(String projectId) async {
    final dir = await _projectsDir();
    final file = File('${dir.path}/$projectId.json');
    if (await file.exists()) {
      await file.delete();
    }
  }
}
