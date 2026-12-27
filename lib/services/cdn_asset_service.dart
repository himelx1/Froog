import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class CdnAssetService {
  CdnAssetService._();

  static const List<String> iconCollections = [
    'lucide',
    'material-symbols',
    'ri',
  ];

  static const List<String> curatedFonts = [
    'Poppins',
    'Inter',
    'Roboto',
    'DM Sans',
    'Plus Jakarta Sans',
    'Montserrat',
    'Lato',
    'Open Sans',
    'Work Sans',
    'Space Grotesk',
    'Playfair Display',
    'Nunito',
    'Raleway',
    'JetBrains Mono',
  ];

  static const List<String> fallbackIcons = [
    'lucide:home',
    'lucide:search',
    'lucide:user',
    'lucide:settings',
    'lucide:bell',
    'lucide:heart',
    'lucide:star',
    'lucide:plus',
    'lucide:x',
    'lucide:check',
    'lucide:chevron-left',
    'lucide:chevron-right',
    'lucide:menu',
    'lucide:share-2',
    'lucide:camera',
    'lucide:image',
    'lucide:mail',
    'lucide:lock',
    'lucide:shopping-bag',
    'lucide:bookmark',
  ];

  static Future<Directory> _cacheDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/froog_cdn_cache');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Searches open-source icon libraries directly from Iconify CDN.
  /// Returns icon identifiers like "lucide:home".
  static Future<CdnSearchResult> searchIcons(
    String query, {
    String? collectionPrefix,
    int limit = 48,
  }) async {
    final q = query.trim().isEmpty ? 'ui' : query.trim();
    final prefix = collectionPrefix ?? iconCollections.join(',');
    final uri = Uri.parse(
      'https://api.iconify.design/search?query=${Uri.encodeQueryComponent(q)}&limit=$limit&prefixes=$prefix',
    );
    try {
      final resp = await http.get(uri).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final icons = (data['icons'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList();
        return CdnSearchResult(icons: icons, isOffline: false);
      }
      return const CdnSearchResult(
        icons: fallbackIcons,
        isOffline: true,
        errorMessage: 'CDN returned an unexpected response.',
      );
    } catch (_) {
      final cached = await listCachedIconNames();
      return CdnSearchResult(
        icons: cached.isNotEmpty ? cached : fallbackIcons,
        isOffline: true,
        errorMessage: 'Offline mode — showing cached/default icon names.',
      );
    }
  }

  /// Fetches an SVG from Iconify CDN (or local cache if already downloaded).
  static Future<String?> fetchSvg(String iconName) async {
    final sanitized = iconName.replaceAll(':', '_').replaceAll('/', '_');
    final dir = await _cacheDir();
    final file = File('${dir.path}/$sanitized.svg');
    if (await file.exists()) {
      final cached = await file.readAsString();
      if (cached.trim().startsWith('<svg')) return cached;
    }

    final parts = iconName.split(':');
    if (parts.length != 2) return null;
    final uri = Uri.parse(
      'https://api.iconify.design/${parts[0]}/${parts[1]}.svg?width=64&height=64',
    );
    try {
      final resp = await http.get(uri).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200 && resp.body.trim().startsWith('<svg')) {
        await file.writeAsString(resp.body);
        return resp.body;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static Future<List<String>> listCachedIconNames() async {
    try {
      final dir = await _cacheDir();
      final files = await dir.list().toList();
      return files
          .whereType<File>()
          .where((f) => f.path.endsWith('.svg'))
          .map((f) {
            final name = f.uri.pathSegments.last.replaceAll('.svg', '');
            final idx = name.indexOf('_');
            if (idx > 0) {
              return '${name.substring(0, idx)}:${name.substring(idx + 1)}';
            }
            return name;
          })
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<int> clearCache() async {
    try {
      final dir = await _cacheDir();
      final files = await dir.list().toList();
      var count = 0;
      for (final f in files) {
        if (f is File) {
          await f.delete();
          count++;
        }
      }
      return count;
    } catch (_) {
      return 0;
    }
  }

  static Future<int> cachedIconCount() async {
    final list = await listCachedIconNames();
    return list.length;
  }
}

class CdnSearchResult {
  final List<String> icons;
  final bool isOffline;
  final String? errorMessage;

  const CdnSearchResult({
    required this.icons,
    required this.isOffline,
    this.errorMessage,
  });
}
