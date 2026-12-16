import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../providers/workout_provider.dart';
import '../widgets/accent_palette.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = WorkoutScope.of(context);
    final profile = provider.activeProfile;
    final palette = AccentPalette.fromTheme(profile.accent);
    final history = provider.activeHistory;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: <Widget>[
        Text(
          'Histórico de ${profile.name}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${history.length} treino(s) concluído(s)',
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        if (history.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.cardSubtle,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              children: <Widget>[
                Icon(LucideIcons.history, size: 32, color: AppColors.textMuted),
                SizedBox(height: 10),
                Text(
                  'Nenhum treino finalizado ainda',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Ao concluir um treino na aba Treino, o registro aparece aqui.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          )
        else
          ...history.map(
            (log) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                log.workoutName,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatIsoDateTime(log.completedAt),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: palette.softBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: palette.softBorder),
                          ),
                          child: Text(
                            '${log.completedExercises}/${log.totalExercises} feitos',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: palette.light,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (log.totalVolumeLoadKg > 0) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        'Volume: ${formatWeight(log.totalVolumeLoadKg)} kg',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: log.exercisesSnapshot
                          .map((snap) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: snap.completed
                                    ? AppColors.background
                                    : AppColors.cardSubtle,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: snap.completed
                                      ? AppColors.borderStrong
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                '${snap.name} • ${formatWeight(snap.weightKg)}kg',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: snap.completed
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted,
                                ),
                              ),
                            );
                          })
                          .toList(growable: false),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
