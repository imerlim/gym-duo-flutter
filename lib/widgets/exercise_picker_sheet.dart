import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/storage_service.dart';
import 'accent_palette.dart';
import 'muscle_anatomy_icon.dart';

typedef AddPickedExercise = void Function({
  required String name,
  required String muscleGroup,
  required int sets,
  required String reps,
  required double weightKg,
  String? gifUrl,
});

class CatalogExercise {
  const CatalogExercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.muscleSlug,
    required this.region,
    required this.equipment,
    required this.gifUrl,
  });

  final String id;
  final String name;
  final String muscleGroup;
  final String muscleSlug;
  final String region;
  final String equipment;
  final String gifUrl;

  factory CatalogExercise.fromJson(Map<String, dynamic> json) {
    final normalizedGif =
        normalizeGifUrl(json['gifUrl']) ?? (json['gifUrl'] as String? ?? '');
    return CatalogExercise(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      muscleGroup: json['muscleGroup'] as String? ?? '',
      muscleSlug: json['muscleSlug'] as String? ?? '',
      region: json['region'] as String? ?? 'upper',
      equipment: json['equipment'] as String? ?? '',
      gifUrl: normalizedGif,
    );
  }
}

class _MuscleMeta {
  const _MuscleMeta(this.name, this.slug);

  final String name;
  final String slug;
}

const List<_MuscleMeta> _upperMuscles = <_MuscleMeta>[
  _MuscleMeta('Peito', 'peito'),
  _MuscleMeta('Tríceps', 'triceps'),
  _MuscleMeta('Ombros', 'ombros'),
  _MuscleMeta('Costas', 'costas'),
  _MuscleMeta('Bíceps', 'biceps'),
  _MuscleMeta('Abdômen', 'abdomen'),
  _MuscleMeta('Antebraço', 'antebraco'),
];

const List<_MuscleMeta> _lowerMuscles = <_MuscleMeta>[
  _MuscleMeta('Pernas', 'pernas'),
  _MuscleMeta('Glúteos', 'gluteos'),
  _MuscleMeta('Adutor/Abdutor', 'adutor-abdutor'),
  _MuscleMeta('Panturrilhas', 'panturrilhas'),
];

List<CatalogExercise>? _cachedCatalog;

Future<List<CatalogExercise>> loadExerciseCatalog() => _loadCatalog();

Future<List<CatalogExercise>> _loadCatalog() async {
  if (_cachedCatalog != null) return _cachedCatalog!;
  final raw = await rootBundle.loadString('assets/data/exercise_catalog.json');
  final decoded = jsonDecode(raw) as List<dynamic>;
  _cachedCatalog = decoded
      .whereType<Map<String, dynamic>>()
      .map(CatalogExercise.fromJson)
      .toList(growable: false);
  return _cachedCatalog!;
}

String _normalizeSearch(String value) {
  const diacritics = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const plain = 'aaaaaeeeeiiiiooooouuuucn';
  final lower = value.toLowerCase().trim();
  final buffer = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    final idx = diacritics.indexOf(ch);
    buffer.write(idx >= 0 ? plain[idx] : ch);
  }
  return buffer.toString();
}

Future<void> showExercisePickerSheet(
  BuildContext context, {
  required AccentPalette palette,
  String? workoutName,
  required AddPickedExercise onAddExercise,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.card,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.9,
      child: _ExercisePickerSheet(
        palette: palette,
        workoutName: workoutName,
        onAddExercise: onAddExercise,
      ),
    ),
  );
}

enum _PickerStep { muscles, exercises }

class _ExercisePickerSheet extends StatefulWidget {
  const _ExercisePickerSheet({
    required this.palette,
    required this.workoutName,
    required this.onAddExercise,
  });

  final AccentPalette palette;
  final String? workoutName;
  final AddPickedExercise onAddExercise;

  @override
  State<_ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<_ExercisePickerSheet> {
  _PickerStep _step = _PickerStep.muscles;
  final Set<String> _selectedMuscles = <String>{};
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _setsCtrl = TextEditingController(text: '3');
  final TextEditingController _repsCtrl = TextEditingController(text: '10-12');
  final TextEditingController _weightCtrl = TextEditingController(text: '0');

  List<CatalogExercise> _catalog = const <CatalogExercise>[];
  Map<String, int> _muscleCounts = const <String, int>{};
  bool _loading = true;
  String? _loadError;

  String? _configuringId;
  final Set<String> _recentlyAddedIds = <String>{};
  final Map<String, Timer> _addedTimers = <String, Timer>{};

  @override
  void initState() {
    super.initState();
    _initCatalog();
  }

  Future<void> _initCatalog() async {
    try {
      final items = await _loadCatalog();
      final counts = <String, int>{};
      for (final item in items) {
        counts[item.muscleGroup] = (counts[item.muscleGroup] ?? 0) + 1;
      }
      if (!mounted) return;
      setState(() {
        _catalog = items;
        _muscleCounts = counts;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Não foi possível carregar o catálogo de exercícios.';
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    for (final timer in _addedTimers.values) {
      timer.cancel();
    }
    _addedTimers.clear();
    _searchCtrl.dispose();
    _setsCtrl.dispose();
    _repsCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  int get _selectedMatchCount {
    var total = 0;
    for (final muscle in _selectedMuscles) {
      total += _muscleCounts[muscle] ?? 0;
    }
    return total;
  }

  List<CatalogExercise> get _filteredExercises {
    if (_selectedMuscles.isEmpty) return const <CatalogExercise>[];
    final q = _normalizeSearch(_searchCtrl.text);
    return _catalog.where((ex) {
      if (!_selectedMuscles.contains(ex.muscleGroup)) return false;
      if (q.isEmpty) return true;
      return _normalizeSearch(ex.name).contains(q) ||
          _normalizeSearch(ex.equipment).contains(q) ||
          _normalizeSearch(ex.muscleGroup).contains(q);
    }).toList(growable: false);
  }

  void _toggleMuscle(String muscle) {
    setState(() {
      if (_selectedMuscles.contains(muscle)) {
        _selectedMuscles.remove(muscle);
      } else {
        _selectedMuscles.add(muscle);
      }
    });
  }

  void _applyMuscles() {
    if (_selectedMuscles.isEmpty) return;
    setState(() {
      _configuringId = null;
      _step = _PickerStep.exercises;
    });
  }

  void _backToMuscles() {
    FocusScope.of(context).unfocus();
    setState(() {
      _configuringId = null;
      _step = _PickerStep.muscles;
    });
  }

  void _toggleConfigure(String exerciseId) {
    setState(() {
      if (_configuringId == exerciseId) {
        _configuringId = null;
        return;
      }
      _configuringId = exerciseId;
      _setsCtrl.text = '3';
      _repsCtrl.text = '10-12';
      _weightCtrl.text = '0';
    });
  }

  void _addExercise(CatalogExercise item) {
    final isConfiguring = _configuringId == item.id;
    final sets = isConfiguring ? (int.tryParse(_setsCtrl.text.trim()) ?? 3) : 3;
    final reps = isConfiguring && _repsCtrl.text.trim().isNotEmpty
        ? _repsCtrl.text.trim()
        : '10-12';
    final weight = isConfiguring
        ? (double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')) ?? 0)
        : 0.0;

    widget.onAddExercise(
      name: item.name,
      muscleGroup: item.muscleGroup,
      sets: sets < 1 ? 1 : sets,
      reps: reps,
      weightKg: weight < 0 ? 0 : weight,
      gifUrl: item.gifUrl,
    );

    _addedTimers[item.id]?.cancel();
    setState(() {
      _recentlyAddedIds.add(item.id);
      _configuringId = null;
    });

    _addedTimers[item.id] = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        _recentlyAddedIds.remove(item.id);
        _addedTimers.remove(item.id);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final palette = widget.palette;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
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
          _buildHeader(palette),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: _loading
                ? Center(
                    child: CircularProgressIndicator(color: palette.primary),
                  )
                : _loadError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _loadError!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : _step == _PickerStep.muscles
                        ? _buildMuscleStep(palette)
                        : _buildExerciseStep(palette),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(AccentPalette palette) {
    final isExercises = _step == _PickerStep.exercises;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
      child: Row(
        children: <Widget>[
          if (isExercises) ...<Widget>[
            IconButton(
              onPressed: _backToMuscles,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.background,
                side: const BorderSide(color: AppColors.border),
                minimumSize: const Size(36, 36),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isExercises
                      ? 'Catálogo de exercícios'
                      : 'Selecionar músculos',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (widget.workoutName != null &&
                    widget.workoutName!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    'Adicionar em ${widget.workoutName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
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
    );
  }

  Widget _buildMuscleStep(AccentPalette palette) {
    final matchCount = _selectedMatchCount;
    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Toque em um ou mais grupos musculares.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (_selectedMuscles.isNotEmpty)
                    GestureDetector(
                      onTap: () => setState(_selectedMuscles.clear),
                      child: Text(
                        'Limpar (${_selectedMuscles.length})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'SUPERIORES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              _buildMuscleGrid(_upperMuscles, crossAxisCount: 3, palette: palette),
              const SizedBox(height: 18),
              const Text(
                'INFERIORES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              _buildMuscleGrid(_lowerMuscles, crossAxisCount: 2, palette: palette),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedMuscles.isEmpty ? null : _applyMuscles,
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primary,
                foregroundColor: palette.onPrimary,
                disabledBackgroundColor: AppColors.border,
                disabledForegroundColor: AppColors.textMuted,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _selectedMuscles.isEmpty
                    ? 'Selecione ao menos 1 músculo'
                    : 'Aplicar ($matchCount exercícios)',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMuscleGrid(
    List<_MuscleMeta> muscles, {
    required int crossAxisCount,
    required AccentPalette palette,
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: muscles.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: crossAxisCount == 3 ? 0.92 : 1.35,
      ),
      itemBuilder: (context, index) {
        final item = muscles[index];
        final isSelected = _selectedMuscles.contains(item.name);
        final count = _muscleCounts[item.name] ?? 0;

        return Material(
          color: isSelected ? palette.softBg : AppColors.background,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => _toggleMuscle(item.name),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? palette.softBorder : AppColors.border,
                ),
              ),
              child: Stack(
                children: <Widget>[
                  if (isSelected)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.softBorder),
                        ),
                        child: Icon(
                          LucideIcons.check,
                          size: 11,
                          color: palette.light,
                        ),
                      ),
                    ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        MuscleAnatomyIcon(
                          muscle: item.name,
                          highlightColor: isSelected
                              ? palette.light
                              : AppColors.textSecondary,
                          selected: isSelected,
                          size: 46,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? palette.light
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          crossAxisCount == 2
                              ? '$count exercícios'
                              : '$count',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildExerciseStep(AccentPalette palette) {
    final exercises = _filteredExercises;
    return Column(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Buscar exercício ou equipamento...',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                        isDense: true,
                        prefixIcon: const Icon(
                          LucideIcons.search,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                onPressed: () => setState(_searchCtrl.clear),
                                icon: const Icon(
                                  LucideIcons.x,
                                  size: 15,
                                  color: AppColors.textMuted,
                                ),
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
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
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _backToMuscles,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.background,
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.borderStrong),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(
                      LucideIcons.slidersHorizontal,
                      size: 14,
                      color: palette.light,
                    ),
                    label: const Text(
                      'Editar músculos',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  ..._selectedMuscles.map(
                    (muscle) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.softBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: palette.softBorder),
                      ),
                      child: Text(
                        muscle,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: palette.light,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '${exercises.length} encontrado(s)',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: exercises.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const <Widget>[
                        Icon(
                          LucideIcons.dumbbell,
                          size: 30,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Nenhum exercício encontrado',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Tente limpar a busca ou selecionar outros músculos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: exercises.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _buildExerciseItem(exercises[index], palette),
                ),
        ),
      ],
    );
  }

  Widget _buildExerciseItem(CatalogExercise item, AccentPalette palette) {
    final isAdded = _recentlyAddedIds.contains(item.id);
    final isConfiguring = _configuringId == item.id;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  item.gifUrl,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const Icon(
                    LucideIcons.dumbbell,
                    size: 22,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: palette.softBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: palette.softBorder),
                          ),
                          child: Text(
                            item.muscleGroup,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: palette.light,
                            ),
                          ),
                        ),
                        if (item.equipment.isNotEmpty)
                          Text(
                            item.equipment,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  ElevatedButton.icon(
                    onPressed: () => _addExercise(item),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isAdded ? palette.softBg : palette.primary,
                      foregroundColor:
                          isAdded ? palette.light : palette.onPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: isAdded
                            ? BorderSide(color: palette.softBorder)
                            : BorderSide.none,
                      ),
                    ),
                    icon: Icon(
                      isAdded ? LucideIcons.check : LucideIcons.plus,
                      size: 14,
                    ),
                    label: Text(
                      isAdded ? 'Adicionado' : 'Adicionar',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  GestureDetector(
                    onTap: () => _toggleConfigure(item.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        isConfiguring ? 'Fechar ajuste' : 'Ajustar',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (isConfiguring) ...<Widget>[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _buildConfigField(
                    label: 'Séries',
                    controller: _setsCtrl,
                    palette: palette,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildConfigField(
                    label: 'Reps',
                    controller: _repsCtrl,
                    palette: palette,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildConfigField(
                    label: 'Carga (kg)',
                    controller: _weightCtrl,
                    palette: palette,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConfigField({
    required String label,
    required TextEditingController controller,
    required AccentPalette palette,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 8,
            ),
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: palette.primary),
            ),
          ),
        ),
      ],
    );
  }
}
