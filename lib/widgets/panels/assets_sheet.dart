import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/device_preset.dart';
import '../../services/cdn_asset_service.dart';
import '../../state/editor_controller.dart';
import '../../theme/froog_theme.dart';
import '../common/froog_controls.dart';

class AssetsSheet extends StatefulWidget {
  const AssetsSheet({super.key});

  @override
  State<AssetsSheet> createState() => _AssetsSheetState();
}

class _AssetsSheetState extends State<AssetsSheet> {
  int _tab = 0; // 0 = Frames, 1 = CDN Icons, 2 = Sections, 3 = Image
  String _selectedBrand = 'iPhone';
  final TextEditingController _iconSearchCtrl = TextEditingController();
  final TextEditingController _customW = TextEditingController(text: '390');
  final TextEditingController _customH = TextEditingController(text: '844');
  final TextEditingController _customR = TextEditingController(text: '32');

  List<String> _iconResults = CdnAssetService.fallbackIcons;
  bool _loadingIcons = false;
  bool _offlineIcons = false;
  String? _iconMessage;
  String _collectionFilter = 'all';

  @override
  void initState() {
    super.initState();
    _searchIcons('home');
  }

  @override
  void dispose() {
    _iconSearchCtrl.dispose();
    _customW.dispose();
    _customH.dispose();
    _customR.dispose();
    super.dispose();
  }

  Future<void> _searchIcons(String query) async {
    setState(() {
      _loadingIcons = true;
      _iconMessage = null;
    });
    final res = await CdnAssetService.searchIcons(
      query,
      collectionPrefix: _collectionFilter == 'all' ? null : _collectionFilter,
    );
    if (!mounted) return;
    setState(() {
      _loadingIcons = false;
      _iconResults = res.icons;
      _offlineIcons = res.isOffline;
      _iconMessage = res.errorMessage;
    });
  }

  Future<void> _insertIcon(String iconName, EditorController editor) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Fetching $iconName from CDN...'),
        duration: const Duration(milliseconds: 900),
      ),
    );
    final svg = await CdnAssetService.fetchSvg(iconName);
    if (!mounted) return;
    if (svg == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not download icon. Check your connection.'),
        ),
      );
      return;
    }
    await editor.addIconNode(iconName, svg);
    editor.closePanel();
  }

  Future<void> _pickImage(EditorController editor) async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file != null) {
        await editor.addImageNode(file.path);
        editor.closePanel();
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open image picker.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<EditorController>();

    return Container(
      height: 310,
      decoration: const BoxDecoration(
        color: FroogTheme.surface,
        border: Border(top: BorderSide(color: FroogTheme.border, width: 1)),
      ),
      child: Column(
        children: [
          // Top subpage tabs
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: FroogTheme.borderSubtle, width: 1),
              ),
            ),
            child: Row(
              children: [
                _tabChip('Frames', 0),
                _tabChip('Icons', 1),
                _tabChip('Sections', 2),
                _tabChip('Image', 3),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: editor.closePanel,
                ),
              ],
            ),
          ),

          Expanded(
            child: switch (_tab) {
              0 => _buildFramesTab(editor),
              1 => _buildIconsTab(editor),
              2 => _buildSectionsTab(editor),
              _ => _buildImageTab(editor),
            },
          ),
        ],
      ),
    );
  }

  Widget _tabChip(String label, int index) {
    final isSel = _tab == index;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: isSel ? FroogTheme.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            label,
            style: FroogTheme.uiText(
              size: 11.5,
              weight: isSel ? FontWeight.w600 : FontWeight.w400,
              color: isSel ? FroogTheme.accent : FroogTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFramesTab(EditorController editor) {
    final presets = DevicePresets.byBrand(_selectedBrand);
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: DevicePresets.brands.map((brand) {
              final isSel = brand == _selectedBrand;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(
                    brand,
                    style: FroogTheme.uiText(
                      size: 11,
                      color: isSel
                          ? FroogTheme.textPrimary
                          : FroogTheme.textSecondary,
                    ),
                  ),
                  selected: isSel,
                  selectedColor: FroogTheme.accent,
                  backgroundColor: FroogTheme.surfaceElevated,
                  side: const BorderSide(color: FroogTheme.border, width: 0.8),
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _selectedBrand = brand),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        ...presets.map(
          (p) => InkWell(
            onTap: () {
              editor.addFrameFromPreset(p);
              editor.closePanel();
            },
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: FroogTheme.borderSubtle, width: 0.6),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.smartphone, size: 14, color: FroogTheme.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(p.name, style: FroogTheme.uiText(size: 11.5)),
                  ),
                  Text(
                    p.dimensionLabel,
                    style: FroogTheme.numText(
                      size: 10.5,
                      color: FroogTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Custom Screen Size',
          style: FroogTheme.uiText(
            size: 11,
            weight: FontWeight.w600,
            color: FroogTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _miniField('W', _customW),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _miniField('H', _customH),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _miniField('R', _customR),
            ),
            const SizedBox(width: 6),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: FroogTheme.accent,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: const Size(0, 30),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(FroogTheme.rSmall),
                ),
              ),
              onPressed: () {
                final w = double.tryParse(_customW.text) ?? 390;
                final h = double.tryParse(_customH.text) ?? 844;
                final r = double.tryParse(_customR.text) ?? 0;
                editor.addCustomFrame('Custom ${w.toInt()}×${h.toInt()}', w, h, r);
                editor.closePanel();
              },
              child: Text('Add', style: FroogTheme.uiText(size: 11, weight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _miniField(String label, TextEditingController ctrl) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: FroogTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(FroogTheme.rSmall),
        border: Border.all(color: FroogTheme.border),
      ),
      child: Row(
        children: [
          Text(label, style: FroogTheme.uiText(size: 10, color: FroogTheme.textMuted)),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: ctrl,
              style: FroogTheme.numText(size: 11),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconsTab(EditorController editor) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FroogSearchBox(
                  controller: _iconSearchCtrl,
                  hint: 'Search Lucide, Material, Remix icons...',
                  onSubmitted: _searchIcons,
                  onClear: () {
                    _iconSearchCtrl.clear();
                    _searchIcons('ui');
                  },
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 96,
                child: FroogDropdown<String>(
                  value: _collectionFilter,
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All CDN')),
                    DropdownMenuItem(value: 'lucide', child: Text('Lucide')),
                    DropdownMenuItem(value: 'material-symbols', child: Text('Material')),
                    DropdownMenuItem(value: 'ri', child: Text('Remix')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _collectionFilter = v);
                      _searchIcons(_iconSearchCtrl.text);
                    }
                  },
                ),
              ),
            ],
          ),
          if (_offlineIcons && _iconMessage != null) ...[
            const SizedBox(height: 6),
            Text(
              _iconMessage!,
              style: FroogTheme.uiText(size: 10, color: FroogTheme.warning),
            ),
          ],
          const SizedBox(height: 8),
          Expanded(
            child: _loadingIcons
                ? const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: FroogTheme.accent,
                      ),
                    ),
                  )
                : GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 2.4,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemCount: _iconResults.length,
                    itemBuilder: (ctx, i) {
                      final fullName = _iconResults[i];
                      final shortName = fullName.split(':').last;
                      return InkWell(
                        borderRadius: BorderRadius.circular(FroogTheme.rSmall),
                        onTap: () => _insertIcon(fullName, editor),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: FroogTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(FroogTheme.rSmall),
                            border: Border.all(color: FroogTheme.border, width: 0.7),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                shortName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: FroogTheme.uiText(size: 10.5),
                              ),
                              Text(
                                fullName.split(':').first,
                                style: FroogTheme.uiText(
                                  size: 8.5,
                                  color: FroogTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionsTab(EditorController editor) {
    final sections = [
      ('appbar', 'App Bar / Header', 'Top surface with title', Icons.web_asset),
      ('bottomnav', 'Bottom Nav Bar', 'Anchored navigation bar', Icons.dock),
      ('card', 'UI Card', 'Elevated rounded card block', Icons.crop_landscape),
      ('button', 'Primary Button', 'Full-width accent CTA', Icons.smart_button),
      ('input', 'Input Field', 'Form box with placeholder', Icons.input),
    ];
    return ListView(
      padding: const EdgeInsets.all(10),
      children: sections.map((s) {
        return InkWell(
          onTap: () {
            editor.addWireframeSection(s.$1);
            editor.closePanel();
          },
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: FroogTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(FroogTheme.rSmall),
              border: Border.all(color: FroogTheme.border, width: 0.8),
            ),
            child: Row(
              children: [
                Icon(s.$4, size: 18, color: FroogTheme.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.$2, style: FroogTheme.uiText(size: 11.5, weight: FontWeight.w500)),
                      Text(s.$3, style: FroogTheme.uiText(size: 10, color: FroogTheme.textMuted)),
                    ],
                  ),
                ),
                const Icon(Icons.add, size: 16, color: FroogTheme.textMuted),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildImageTab(EditorController editor) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.add_photo_alternate_outlined, size: 36, color: FroogTheme.textMuted),
          const SizedBox(height: 8),
          Text(
            'Place a static image from your device',
            style: FroogTheme.uiText(size: 11.5, color: FroogTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: FroogTheme.accent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(FroogTheme.rMedium),
              ),
            ),
            icon: const Icon(Icons.photo_library_outlined, size: 16),
            label: Text(
              'Choose Image',
              style: FroogTheme.uiText(size: 12, weight: FontWeight.w600),
            ),
            onPressed: () => _pickImage(editor),
          ),
        ],
      ),
    );
  }
}
