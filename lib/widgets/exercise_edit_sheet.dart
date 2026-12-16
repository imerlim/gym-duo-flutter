import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/workout_models.dart';
import '../services/storage_service.dart';
import 'accent_palette.dart';
import 'exercise_picker_sheet.dart';

typedef UpdateExerciseCallback = void Function({
  required String name,
  required String muscleGroup,
  required int sets,
  required String reps,
  required double weightKg,
  String? gifUrl,
  String? tips,
});

Future<void> showExerciseEditSheet(
  BuildContext context, {
  required Exercise exercise,
  required AccentPalette palette,
  required UpdateExerciseCallback onSave,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.card,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _ExerciseEditSheet(
      exercise: exercise,
      palette: palette,
      onSave: onSave,
    ),
  );
}

class _ExerciseEditSheet extends StatefulWidget {
  const _ExerciseEditSheet({
    required this.exercise,
    required this.palette,
    required this.onSave,
  });

  final Exercise exercise;
  final AccentPalette palette;
  final UpdateExerciseCallback onSave;

  @override
  State<_ExerciseEditSheet> createState() => _ExerciseEditSheetState();
}

class _ExerciseEditSheetState extends State<_ExerciseEditSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _muscleCtrl;
  late final TextEditingController _setsCtrl;
  late final TextEditingController _repsCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _gifCtrl;
  late final TextEditingController _tipsCtrl;

  String? _nameError;

  @override
  void initState() {
    super.initState();
    final ex = widget.exercise;
    _nameCtrl = TextEditingController(text: ex.name);
    _muscleCtrl = TextEditingController(text: ex.muscleGroup);
    _setsCtrl = TextEditingController(text: '${ex.sets}');
    _repsCtrl = TextEditingController(text: ex.reps);
    _weightCtrl = TextEditingController(text: formatWeight(ex.weightKg));
    _gifCtrl = TextEditingController(text: ex.gifUrl ?? '');
    _tipsCtrl = TextEditingController(text: ex.tips ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _muscleCtrl.dispose();
    _setsCtrl.dispose();
    _repsCtrl.dispose();
    _weightCtrl.dispose();
    _gifCtrl.dispose();
    _tipsCtrl.dispose();
    super.dispose();
  }

  String? _resolvePreviewAssetPath() {
    final normalized = normalizeGifUrl(_gifCtrl.text);
    if (normalized == null || normalized.contains('://')) return null;
    if (normalized.startsWith('assets/')) return normalized;
    final clean = normalized.startsWith('/') ? normalized.substring(1) : normalized;
    return 'assets/gifs/$clean';
  }

  Future<void> _openGifCatalogPicker() async {
    FocusScope.of(context).unfocus();
    final picked = await showModalBottomSheet<CatalogExercise>(
      context: context,
      backgroundColor: AppColors.card,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.78,
        child: _GifCatalogPickerSheet(palette: widget.palette),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _gifCtrl.text = picked.gifUrl;
      if (_muscleCtrl.text.trim().isEmpty && picked.muscleGroup.isNotEmpty) {
        _muscleCtrl.text = picked.muscleGroup;
      }
    });
  }

  void _handleSave() {
    FocusScope.of(context).unfocus();
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Informe o nome do exercício.');
      return;
    }

    final sets = int.tryParse(_setsCtrl.text.trim()) ?? widget.exercise.sets;
    final reps = _repsCtrl.text.trim();
    final weight =
        double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')) ??
            widget.exercise.weightKg;
    final gif = _gifCtrl.text.trim();
    final tips = _tipsCtrl.text.trim();

    widget.onSave(
      name: name,
      muscleGroup: _muscleCtrl.text.trim(),
      sets: sets < 1 ? 1 : sets,
      reps: reps.isEmpty ? widget.exercise.reps : reps,
      weightKg: weight < 0 ? 0 : weight,
      gifUrl: gif.isEmpty ? null : gif,
      tips: tips.isEmpty ? null : tips,
    );
    Navigator.of(context).pop();
  }

  InputDecoration _inputDecoration(String hint, {String? errorText}) {
    final palette = widget.palette;
    return InputDecoration(
      hintText: hint,
      errorText: errorText,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: palette.primary),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final palette = widget.palette;
    final previewAssetPath = _resolvePreviewAssetPath();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Editar exercício',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.background,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size(36, 36),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(
                    LucideIcons.x,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _fieldLabel('Nome do exercício'),
            TextField(
              controller: _nameCtrl,
              onChanged: (_) {
                if (_nameError != null) {
                  setState(() => _nameError = null);
                }
              },
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textPrimary,
              ),
              decoration: _inputDecoration(
                'Ex: Supino Reto com Halteres',
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: 12),
            _fieldLabel('Grupo muscular'),
            TextField(
              controller: _muscleCtrl,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textPrimary,
              ),
              decoration: _inputDecoration('Ex: Peito, Costas, Quadríceps'),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _fieldLabel('Séries'),
                      TextField(
                        controller: _setsCtrl,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        decoration: _inputDecoration('3'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _fieldLabel('Repetições'),
                      TextField(
                        controller: _repsCtrl,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        decoration: _inputDecoration('10-12'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _fieldLabel('Carga (kg)'),
                      TextField(
                        controller: _weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        decoration: _inputDecoration('0'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _fieldLabel('GIF de demonstração'),
            Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: previewAssetPath != null
                      ? Image.asset(
                          previewAssetPath,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => const Icon(
                            LucideIcons.film,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        )
                      : const Icon(
                          LucideIcons.dumbbell,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _gifCtrl,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textPrimary,
                    ),
                    decoration: _inputDecoration(
                      'assets/gifs/...',
                    ).copyWith(
                      suffixIcon: _gifCtrl.text.isNotEmpty
                          ? IconButton(
                              onPressed: () => setState(() => _gifCtrl.clear()),
                              icon: const Icon(
                                LucideIcons.x,
                                size: 15,
                                color: AppColors.textMuted,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _openGifCatalogPicker,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.background,
                    foregroundColor: palette.light,
                    side: BorderSide(color: palette.softBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Catálogo',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _fieldLabel('Descanso / Dicas'),
            TextField(
              controller: _tipsCtrl,
              maxLines: 3,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.textPrimary,
              ),
              decoration: _inputDecoration(
                'Ex: Descanso: 90s. Escápulas fechadas e descida controlada.',
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.background,
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: AppColors.borderStrong),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.primary,
                      foregroundColor: palette.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(LucideIcons.check, size: 17),
                    label: const Text(
                      'Salvar alterações',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GifCatalogPickerSheet extends StatefulWidget {
  const _GifCatalogPickerSheet({required this.palette});

  final AccentPalette palette;

  @override
  State<_GifCatalogPickerSheet> createState() => _GifCatalogPickerSheetState();
}

class _GifCatalogPickerSheetState extends State<_GifCatalogPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<CatalogExercise> _items = const <CatalogExercise>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final catalog = await loadExerciseCatalog();
      if (!mounted) return;
      setState(() {
        _items = catalog;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<CatalogExercise> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items
        .where(
          (item) =>
              item.name.toLowerCase().contains(q) ||
              item.muscleGroup.toLowerCase().contains(q) ||
              item.equipment.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final filtered = _filtered;

    return Column(
      children: <Widget>[
        const SizedBox(height: 10),
        Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.borderStrong,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
          child: Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Selecionar GIF do catálogo',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.background,
                  side: const BorderSide(color: AppColors.border),
                  minimumSize: const Size(34, 34),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(
                  LucideIcons.x,
                  size: 17,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Buscar exercício ou músculo...',
              hintStyle: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
              isDense: true,
              prefixIcon: const Icon(
                LucideIcons.search,
                size: 16,
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: palette.primary),
              ),
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: _loading
              ? Center(
                  child: CircularProgressIndicator(color: palette.primary),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return InkWell(
                      onTap: () => Navigator.of(context).pop(item),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: item.gifUrl.isNotEmpty
                                  ? Image.asset(
                                      item.gifUrl,
                                      fit: BoxFit.cover,
                                      gaplessPlayback: true,
                                      errorBuilder: (_, _, _) => const Icon(
                                        LucideIcons.film,
                                        size: 16,
                                        color: AppColors.textMuted,
                                      ),
                                    )
                                  : const Icon(
                                      LucideIcons.dumbbell,
                                      size: 16,
                                      color: AppColors.textMuted,
                                    ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.muscleGroup,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              LucideIcons.check,
                              size: 16,
                              color: palette.light,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
