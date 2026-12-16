import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/workout_models.dart';
import '../providers/workout_provider.dart';
import '../widgets/accent_palette.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  String? _selectedWorkoutId;
  final TextEditingController _jsonController = TextEditingController();
  ({bool ok, String message})? _backupFeedback;
  ({bool ok, String message})? _maintenanceFeedback;
  bool _confirmReset = false;
  bool _confirmFactoryReset = false;
  bool _confirmDeleteProfile = false;

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  Workout? _resolveSelectedWorkout(WorkoutProvider provider) {
    final workouts = provider.activeWorkouts;
    if (workouts.isEmpty) return null;
    if (_selectedWorkoutId != null) {
      for (final w in workouts) {
        if (w.id == _selectedWorkoutId) return w;
      }
    }
    return provider.activeWorkout ?? workouts.first;
  }

  Future<void> _handleExportJson(WorkoutProvider provider) async {
    final exported = provider.exportBackup();
    _jsonController.text = exported;
    await Clipboard.setData(ClipboardData(text: exported));
    if (!mounted) return;
    setState(() {
      _backupFeedback = (
        ok: true,
        message: 'JSON gerado e copiado para a área de transferência.',
      );
    });
  }

  void _handleImportJson(WorkoutProvider provider) {
    final result = provider.importBackup(_jsonController.text);
    setState(() {
      if (result.ok) {
        _backupFeedback = (ok: true, message: 'Backup restaurado com sucesso!');
      } else {
        _backupFeedback = (
          ok: false,
          message: result.error ?? 'Falha ao importar JSON.',
        );
      }
    });
  }

  Future<void> _handleSaveCustomBase(WorkoutProvider provider) async {
    final ok = await provider.saveCurrentAsCustomBase();
    if (!mounted) return;
    setState(() {
      _confirmReset = false;
      _confirmFactoryReset = false;
      _maintenanceFeedback = ok
          ? (
              ok: true,
              message: 'Estado atual salvo como sua base personalizada.',
            )
          : (
              ok: false,
              message: 'Não foi possível salvar a base personalizada.',
            );
    });
  }

  void _handleResetSeed(WorkoutProvider provider) {
    if (!_confirmReset) {
      setState(() {
        _confirmReset = true;
        _confirmFactoryReset = false;
      });
      return;
    }
    final restoredCustom = provider.resetToBase();
    setState(() {
      _confirmReset = false;
      _confirmFactoryReset = false;
      _maintenanceFeedback = (
        ok: true,
        message: restoredCustom
            ? 'Dados restaurados para a sua base personalizada salva.'
            : 'Dados restaurados para o padrão inicial (Igor e Amanda).',
      );
    });
  }

  Future<void> _handleFactoryReset(WorkoutProvider provider) async {
    if (!_confirmFactoryReset) {
      setState(() {
        _confirmFactoryReset = true;
        _confirmReset = false;
      });
      return;
    }
    await provider.resetToFactoryDefault();
    if (!mounted) return;
    setState(() {
      _confirmFactoryReset = false;
      _confirmReset = false;
      _maintenanceFeedback = (
        ok: true,
        message: 'Base personalizada removida e padrão de fábrica restaurado.',
      );
    });
  }

  void _handleDeleteProfile(WorkoutProvider provider) {
    if (!_confirmDeleteProfile) {
      setState(() => _confirmDeleteProfile = true);
      return;
    }
    provider.deleteProfile(provider.activeProfile.id);
    setState(() => _confirmDeleteProfile = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = WorkoutScope.of(context);
    final profile = provider.activeProfile;
    final palette = AccentPalette.fromTheme(profile.accent);
    final selectedWorkout = _resolveSelectedWorkout(provider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Remover Exercícios',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Perfil ativo: ${profile.name}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selectedWorkout != null &&
                      provider.activeWorkouts.length > 1)
                    TextButton(
                      onPressed: () =>
                          provider.deleteWorkout(selectedWorkout.id),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.danger.withValues(
                          alpha: 0.12,
                        ),
                        foregroundColor: const Color(0xFFFCA5A5),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: AppColors.danger.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                      child: const Text(
                        'Excluir ficha',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: provider.activeWorkouts
                      .map((w) {
                        final selected = selectedWorkout?.id == w.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _selectedWorkoutId = w.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? palette.softBg
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected
                                      ? palette.softBorder
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                w.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? palette.light
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      })
                      .toList(growable: false),
                ),
              ),
              const SizedBox(height: 12),
              if (selectedWorkout == null || selectedWorkout.exercises.isEmpty)
                const Text(
                  'Nenhum exercício nesta ficha para remover.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                )
              else
                ...selectedWorkout.exercises.map(
                  (ex) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  ex.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${ex.muscleGroup} • ${formatWeight(ex.weightKg)} kg',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => provider.removeExercise(
                              ex.id,
                              workoutId: selectedWorkout.id,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.card,
                              side: const BorderSide(color: AppColors.border),
                            ),
                            icon: const Icon(
                              LucideIcons.trash2,
                              size: 16,
                              color: Color(0xFFF87171),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Backup e Restauração (JSON)',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Compatível 100% com a versão Web para exportar e importar sem conversão.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _handleExportJson(provider),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.background,
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.borderStrong),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(
                        LucideIcons.clipboardCopy,
                        size: 16,
                        color: palette.light,
                      ),
                      label: const Text(
                        'Gerar / Copiar',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _handleImportJson(provider),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.primary,
                        foregroundColor: palette.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(LucideIcons.upload, size: 16),
                      label: const Text(
                        'Importar JSON',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _jsonController,
                maxLines: 7,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  height: 1.4,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Cole aqui o JSON exportado para restaurar perfis, treinos, cargas e histórico...',
                  hintStyle: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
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
              if (_backupFeedback != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (_backupFeedback!.ok
                                ? const Color(0xFF10B981)
                                : AppColors.danger)
                            .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          (_backupFeedback!.ok
                                  ? const Color(0xFF10B981)
                                  : AppColors.danger)
                              .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        _backupFeedback!.ok
                            ? LucideIcons.download
                            : LucideIcons.info,
                        size: 15,
                        color: _backupFeedback!.ok
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFFFCA5A5),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _backupFeedback!.message,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Manutenção',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (provider.hasCustomBase) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  'Base personalizada salva neste dispositivo.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: palette.light,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (provider.profiles.length > 1) ...<Widget>[
                OutlinedButton.icon(
                  onPressed: () => _handleDeleteProfile(provider),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.danger.withValues(alpha: 0.1),
                    foregroundColor: const Color(0xFFFCA5A5),
                    side: BorderSide(
                      color: AppColors.danger.withValues(alpha: 0.35),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(LucideIcons.trash2, size: 16),
                  label: Text(
                    _confirmDeleteProfile
                        ? 'Confirmar exclusão de ${profile.name}'
                        : 'Excluir perfil ${profile.name}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                onPressed: () => _handleSaveCustomBase(provider),
                style: OutlinedButton.styleFrom(
                  backgroundColor: palette.softBg,
                  foregroundColor: palette.light,
                  side: BorderSide(color: palette.softBorder),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(LucideIcons.save, size: 16),
                label: const Text(
                  'Salvar como minha base',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _handleResetSeed(provider),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.background,
                  foregroundColor: AppColors.textSecondary,
                  side: const BorderSide(color: AppColors.borderStrong),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(LucideIcons.rotateCcw, size: 16),
                label: Text(
                  provider.hasCustomBase
                      ? (_confirmReset
                            ? 'Toque novamente para restaurar sua base'
                            : 'Restaurar minha base salva')
                      : (_confirmReset
                            ? 'Toque novamente para confirmar restauração padrão'
                            : 'Restaurar dados iniciais (Igor e Amanda)'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (provider.hasCustomBase) ...<Widget>[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _handleFactoryReset(provider),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.background,
                    foregroundColor: const Color(0xFFFCA5A5),
                    side: BorderSide(
                      color: AppColors.danger.withValues(alpha: 0.3),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(LucideIcons.refreshCcw, size: 16),
                  label: Text(
                    _confirmFactoryReset
                        ? 'Toque novamente para limpar base e restaurar fábrica'
                        : 'Restaurar padrão de fábrica',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              if (_maintenanceFeedback != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (_maintenanceFeedback!.ok
                                ? const Color(0xFF10B981)
                                : AppColors.danger)
                            .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          (_maintenanceFeedback!.ok
                                  ? const Color(0xFF10B981)
                                  : AppColors.danger)
                              .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        _maintenanceFeedback!.ok
                            ? LucideIcons.check
                            : LucideIcons.info,
                        size: 15,
                        color: _maintenanceFeedback!.ok
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFFFCA5A5),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _maintenanceFeedback!.message,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
