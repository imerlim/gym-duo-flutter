import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/workout_models.dart';
import '../providers/workout_provider.dart';
import '../widgets/accent_palette.dart';
import '../widgets/exercise_card.dart';
import '../widgets/exercise_edit_sheet.dart';
import '../widgets/exercise_picker_sheet.dart';
import '../widgets/gif_preview_sheet.dart';

class WorkoutTab extends StatefulWidget {
  const WorkoutTab({super.key});

  @override
  State<WorkoutTab> createState() => _WorkoutTabState();
}

class _WorkoutTabState extends State<WorkoutTab> {
  bool _showNewWorkoutForm = false;
  final TextEditingController _workoutNameCtrl = TextEditingController();
  final TextEditingController _workoutDescCtrl = TextEditingController();

  @override
  void dispose() {
    _workoutNameCtrl.dispose();
    _workoutDescCtrl.dispose();
    super.dispose();
  }

  void _handleCreateWorkout(WorkoutProvider provider) {
    if (!provider.addWorkout(
      _workoutNameCtrl.text,
      description: _workoutDescCtrl.text,
    )) {
      return;
    }
    _workoutNameCtrl.clear();
    _workoutDescCtrl.clear();
    setState(() => _showNewWorkoutForm = false);
  }

  void _handleFinishWorkout(
    BuildContext context,
    WorkoutProvider provider,
    AccentPalette palette,
  ) {
    FocusScope.of(context).unfocus();
    final log = provider.finishActiveWorkout();
    if (log == null) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: palette.softBorder),
          ),
          content: Row(
            children: <Widget>[
              Icon(LucideIcons.checkCircle2, size: 18, color: palette.light),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${log.workoutName} salvo no histórico (${log.completedExercises}/${log.totalExercises} feitos).',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _confirmDeleteExercise(
    BuildContext context,
    WorkoutProvider provider,
    Exercise exercise,
  ) async {
    FocusScope.of(context).unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text(
          'Excluir exercício',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Remover "${exercise.name}" desta ficha?',
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.textSecondary,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFFCA5A5),
              backgroundColor: AppColors.danger.withValues(alpha: 0.14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Excluir',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      provider.removeExercise(exercise.id);
    }
  }

  InputDecoration _fieldDecoration(
    String hint,
    AccentPalette palette, {
    EdgeInsetsGeometry? contentPadding,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      isDense: true,
      contentPadding:
          contentPadding ??
          const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = WorkoutScope.of(context);
    final palette = AccentPalette.fromTheme(provider.activeProfile.accent);
    final activeWorkout = provider.activeWorkout;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              ...provider.activeWorkouts.map((workout) {
                final selected = activeWorkout?.id == workout.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => provider.setActiveWorkout(workout.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? palette.softBg : AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? palette.softBorder
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        workout.name,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? palette.light
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
              GestureDetector(
                onTap: () =>
                    setState(() => _showNewWorkoutForm = !_showNewWorkoutForm),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cardSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderStrong),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        LucideIcons.plus,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Ficha',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_showNewWorkoutForm) ...<Widget>[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: <Widget>[
                TextField(
                  controller: _workoutNameCtrl,
                  maxLength: 40,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                  ),
                  decoration: _fieldDecoration(
                    'Nome da ficha (ex: Treino C - Glúteos)',
                    palette,
                  ).copyWith(counterText: ''),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _workoutDescCtrl,
                        maxLength: 60,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12.5,
                        ),
                        decoration: _fieldDecoration(
                          'Descrição opcional',
                          palette,
                        ).copyWith(counterText: ''),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => _handleCreateWorkout(provider),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.primary,
                        foregroundColor: palette.onPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Adicionar',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (activeWorkout != null) ...<Widget>[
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            activeWorkout.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (activeWorkout.description != null) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              activeWorkout.description!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            '${provider.completedCount} de ${provider.totalCount} exercícios concluídos',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${provider.progressPercent}%',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: palette.light,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: provider.progressPercent / 100,
                    minHeight: 9,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(palette.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (activeWorkout.exercises.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.cardSubtle,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                children: <Widget>[
                  Text(
                    'Nenhum exercício nesta ficha',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Use o botão abaixo para adicionar seu primeiro exercício.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            )
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              proxyDecorator: (child, index, animation) => Material(
                color: Colors.transparent,
                elevation: 6,
                borderRadius: BorderRadius.circular(18),
                child: child,
              ),
              onReorder: (oldIndex, newIndex) {
                FocusScope.of(context).unfocus();
                provider.reorderExercises(oldIndex, newIndex);
              },
              itemCount: activeWorkout.exercises.length,
              itemBuilder: (context, index) {
                final exercise = activeWorkout.exercises[index];
                return Padding(
                  key: ValueKey(exercise.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ExerciseCard(
                    key: ValueKey(exercise.id),
                    exercise: exercise,
                    palette: palette,
                    reorderIndex: index,
                    onPreviewTap: () => showGifPreviewSheet(
                      context,
                      exercise: exercise,
                      palette: palette,
                    ),
                    onWeightChanged: (weight) =>
                        provider.updateExerciseWeight(exercise.id, weight),
                    onToggleCompleted: () =>
                        provider.toggleExerciseCompleted(exercise.id),
                    onEditTap: () {
                      FocusScope.of(context).unfocus();
                      showExerciseEditSheet(
                        context,
                        exercise: exercise,
                        palette: palette,
                        onSave: ({
                          required String name,
                          required String muscleGroup,
                          required int sets,
                          required String reps,
                          required double weightKg,
                          String? gifUrl,
                          String? tips,
                        }) {
                          provider.updateExercise(
                            exerciseId: exercise.id,
                            name: name,
                            muscleGroup: muscleGroup,
                            sets: sets,
                            reps: reps,
                            weightKg: weightKg,
                            gifUrl: gifUrl,
                            tips: tips,
                          );
                        },
                      );
                    },
                    onDeleteTap: () => _confirmDeleteExercise(
                      context,
                      provider,
                      exercise,
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: () => showExercisePickerSheet(
              context,
              palette: palette,
              workoutName: activeWorkout.name,
              onAddExercise: ({
                required String name,
                required String muscleGroup,
                required int sets,
                required String reps,
                required double weightKg,
                String? gifUrl,
              }) {
                provider.addExercise(
                  name: name,
                  muscleGroup: muscleGroup,
                  sets: sets,
                  reps: reps,
                  weightKg: weightKg,
                  gifUrl: gifUrl,
                );
              },
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.cardSubtle,
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: Icon(LucideIcons.plus, size: 16, color: palette.light),
            label: const Text(
              'Adicionar exercício',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (activeWorkout.exercises.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () => _handleFinishWorkout(context, provider, palette),
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primary,
                foregroundColor: palette.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(LucideIcons.checkCircle2, size: 20),
              label: const Text(
                'Finalizar Treino',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
