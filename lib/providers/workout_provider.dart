import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../models/workout_models.dart';
import '../services/storage_service.dart';

class WorkoutProvider extends ChangeNotifier {
  WorkoutProvider(this._storage)
      : _state = _storage.loadState(),
        _hasCustomBase = _storage.loadCustomBase() != null;

  final StorageService _storage;
  final Random _random = Random();
  AppState _state;
  bool _hasCustomBase;

  AppState get state => _state;
  bool get hasCustomBase => _hasCustomBase;

  List<UserProfile> get profiles => _state.profiles;

  UserProfile get activeProfile => _state.profiles.firstWhere(
        (p) => p.id == _state.activeProfileId,
        orElse: () => _state.profiles.first,
      );

  List<Workout> get activeWorkouts => activeProfile.workouts;

  Workout? get activeWorkout {
    final profile = activeProfile;
    if (profile.workouts.isEmpty) return null;
    for (final w in profile.workouts) {
      if (w.id == profile.activeWorkoutId) return w;
    }
    return profile.workouts.first;
  }

  List<WorkoutHistoryLog> get activeHistory => activeProfile.history;

  int get completedCount {
    final workout = activeWorkout;
    if (workout == null) return 0;
    return workout.exercises.where((ex) => ex.completed).length;
  }

  int get totalCount => activeWorkout?.exercises.length ?? 0;

  int get progressPercent {
    if (totalCount == 0) return 0;
    return ((completedCount / totalCount) * 100).round();
  }

  void _commit(AppState nextState) {
    _state = nextState.copyWith(
      schemaVersion: schemaVersion,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    notifyListeners();
    unawaited(_storage.saveState(_state));
  }

  void _updateActiveProfile(UserProfile Function(UserProfile current) update) {
    final current = activeProfile;
    final updatedProfiles = _state.profiles
        .map((p) => p.id == current.id ? update(p) : p)
        .toList(growable: false);
    _commit(_state.copyWith(profiles: updatedProfiles));
  }

  String _createId(String prefix) {
    final ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final rand = _random.nextInt(1 << 20).toRadixString(36);
    return '$prefix-$ts-$rand';
  }

  void setActiveProfile(String profileId) {
    final idx = _state.profiles.indexWhere((p) => p.id == profileId);
    if (idx == -1) return;

    final target = _state.profiles[idx];
    final hasValidWorkout = target.activeWorkoutId != null &&
        target.workouts.any((w) => w.id == target.activeWorkoutId);

    var updatedProfiles = _state.profiles;
    if (!hasValidWorkout) {
      final fallbackId =
          target.workouts.isNotEmpty ? target.workouts.first.id : null;
      updatedProfiles = _state.profiles
          .map(
            (p) => p.id == target.id
                ? p.copyWith(
                    activeWorkoutId: fallbackId,
                    clearActiveWorkout: fallbackId == null,
                  )
                : p,
          )
          .toList(growable: false);
    }

    _commit(
      _state.copyWith(
        activeProfileId: target.id,
        profiles: updatedProfiles,
      ),
    );
  }

  bool addProfile(String name, {AccentTheme accent = AccentTheme.sky}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;

    final profileId = _createId('profile');
    final starterWorkoutId = _createId('workout');
    final newProfile = UserProfile(
      id: profileId,
      name: trimmed,
      accent: accent,
      activeWorkoutId: starterWorkoutId,
      workouts: <Workout>[
        Workout(
          id: starterWorkoutId,
          name: 'Treino A',
          description: 'Ficha inicial',
          exercises: const <Exercise>[],
        ),
      ],
      history: const <WorkoutHistoryLog>[],
    );

    _commit(
      _state.copyWith(
        activeProfileId: profileId,
        profiles: <UserProfile>[..._state.profiles, newProfile],
      ),
    );
    return true;
  }

  bool deleteProfile(String profileId) {
    if (_state.profiles.length <= 1) return false;
    final remaining =
        _state.profiles.where((p) => p.id != profileId).toList(growable: false);
    if (remaining.length == _state.profiles.length) return false;

    final nextActiveId = _state.activeProfileId == profileId
        ? remaining.first.id
        : _state.activeProfileId;

    _commit(
      _state.copyWith(
        activeProfileId: nextActiveId,
        profiles: remaining,
      ),
    );
    return true;
  }

  void setActiveWorkout(String workoutId) {
    if (!activeWorkouts.any((w) => w.id == workoutId)) return;
    _updateActiveProfile((p) => p.copyWith(activeWorkoutId: workoutId));
  }

  bool addWorkout(String name, {String? description}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;

    final workoutId = _createId('workout');
    final trimmedDesc = description?.trim();
    final newWorkout = Workout(
      id: workoutId,
      name: trimmed,
      description:
          trimmedDesc != null && trimmedDesc.isNotEmpty ? trimmedDesc : null,
      exercises: const <Exercise>[],
    );

    _updateActiveProfile(
      (p) => p.copyWith(
        activeWorkoutId: workoutId,
        workouts: <Workout>[...p.workouts, newWorkout],
      ),
    );
    return true;
  }

  bool deleteWorkout(String workoutId) {
    final profile = activeProfile;
    final remaining =
        profile.workouts.where((w) => w.id != workoutId).toList(growable: false);
    if (remaining.length == profile.workouts.length) return false;

    final nextActiveWorkoutId = profile.activeWorkoutId == workoutId
        ? (remaining.isNotEmpty ? remaining.first.id : null)
        : profile.activeWorkoutId;

    _updateActiveProfile(
      (p) => p.copyWith(
        workouts: remaining,
        activeWorkoutId: nextActiveWorkoutId,
        clearActiveWorkout: nextActiveWorkoutId == null,
      ),
    );
    return true;
  }

  bool addExercise({
    required String name,
    required String muscleGroup,
    required int sets,
    required String reps,
    required double weightKg,
    String? gifUrl,
    String? tips,
  }) {
    final workout = activeWorkout;
    if (workout == null) return false;

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return false;

    final trimmedGroup = muscleGroup.trim();
    final trimmedReps = reps.trim();
    final trimmedGif = gifUrl?.trim();
    final trimmedTips = tips?.trim();

    final exercise = Exercise(
      id: _createId('ex'),
      name: trimmedName,
      muscleGroup: trimmedGroup.isEmpty ? 'Geral' : trimmedGroup,
      sets: sets > 0 ? sets : 3,
      reps: trimmedReps.isEmpty ? '10-12' : trimmedReps,
      weightKg: weightKg.isFinite && weightKg >= 0 ? weightKg : 0,
      completed: false,
      gifUrl: trimmedGif != null && trimmedGif.isNotEmpty ? trimmedGif : null,
      tips: trimmedTips != null && trimmedTips.isNotEmpty ? trimmedTips : null,
    );

    _updateActiveProfile(
      (p) => p.copyWith(
        workouts: p.workouts
            .map(
              (w) => w.id == workout.id
                  ? w.copyWith(exercises: <Exercise>[...w.exercises, exercise])
                  : w,
            )
            .toList(growable: false),
      ),
    );
    return true;
  }

  void updateExerciseWeight(String exerciseId, double weightKg) {
    final workout = activeWorkout;
    if (workout == null) return;

    final sanitized = weightKg.isFinite && weightKg >= 0 ? weightKg : 0.0;
    var changed = false;

    final nextExercises = workout.exercises.map((ex) {
      if (ex.id != exerciseId) return ex;
      changed = true;
      return ex.copyWith(weightKg: sanitized);
    }).toList(growable: false);

    if (!changed) return;

    _updateActiveProfile(
      (p) => p.copyWith(
        workouts: p.workouts
            .map(
              (w) => w.id == workout.id ? w.copyWith(exercises: nextExercises) : w,
            )
            .toList(growable: false),
      ),
    );
  }

  void toggleExerciseCompleted(String exerciseId) {
    final workout = activeWorkout;
    if (workout == null) return;

    var changed = false;
    final nextExercises = workout.exercises.map((ex) {
      if (ex.id != exerciseId) return ex;
      changed = true;
      return ex.copyWith(completed: !ex.completed);
    }).toList(growable: false);

    if (!changed) return;

    _updateActiveProfile(
      (p) => p.copyWith(
        workouts: p.workouts
            .map(
              (w) => w.id == workout.id ? w.copyWith(exercises: nextExercises) : w,
            )
            .toList(growable: false),
      ),
    );
  }

  bool removeExercise(String exerciseId, {String? workoutId}) {
    final targetWorkoutId = workoutId ?? activeWorkout?.id;
    if (targetWorkoutId == null) return false;

    var removed = false;
    final nextWorkouts = activeProfile.workouts.map((w) {
      if (w.id != targetWorkoutId) return w;
      final filtered =
          w.exercises.where((ex) => ex.id != exerciseId).toList(growable: false);
      if (filtered.length != w.exercises.length) {
        removed = true;
        return w.copyWith(exercises: filtered);
      }
      return w;
    }).toList(growable: false);

    if (!removed) return false;

    _updateActiveProfile((p) => p.copyWith(workouts: nextWorkouts));
    return true;
  }

  void reorderExercises(int oldIndex, int newIndex) {
    final workout = activeWorkout;
    if (workout == null) return;
    final count = workout.exercises.length;
    if (oldIndex < 0 || oldIndex >= count || newIndex < 0 || newIndex > count) {
      return;
    }

    final targetIndex = newIndex > oldIndex ? newIndex - 1 : newIndex;
    if (targetIndex == oldIndex) return;

    final reordered = List<Exercise>.of(workout.exercises);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(targetIndex, moved);

    _updateActiveProfile(
      (p) => p.copyWith(
        workouts: p.workouts
            .map(
              (w) => w.id == workout.id
                  ? w.copyWith(exercises: List<Exercise>.unmodifiable(reordered))
                  : w,
            )
            .toList(growable: false),
      ),
    );
  }

  bool updateExercise({
    required String exerciseId,
    required String name,
    required String muscleGroup,
    required int sets,
    required String reps,
    required double weightKg,
    String? gifUrl,
    String? tips,
    String? workoutId,
  }) {
    final targetWorkoutId = workoutId ?? activeWorkout?.id;
    if (targetWorkoutId == null) return false;

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return false;

    final trimmedGroup = muscleGroup.trim();
    final trimmedReps = reps.trim();
    final normalizedGif = normalizeGifUrl(gifUrl);
    final trimmedTips = tips?.trim();
    final sanitizedSets = sets > 0 ? sets : 1;
    final sanitizedWeight =
        weightKg.isFinite && weightKg >= 0 ? weightKg : 0.0;

    var changed = false;
    final nextWorkouts = activeProfile.workouts.map((w) {
      if (w.id != targetWorkoutId) return w;
      final nextExercises = w.exercises.map((ex) {
        if (ex.id != exerciseId) return ex;
        changed = true;
        return ex.copyWith(
          name: trimmedName,
          muscleGroup: trimmedGroup.isEmpty ? 'Geral' : trimmedGroup,
          sets: sanitizedSets,
          reps: trimmedReps.isEmpty ? '10-12' : trimmedReps,
          weightKg: sanitizedWeight,
          gifUrl: normalizedGif,
          clearGifUrl: normalizedGif == null,
          tips: trimmedTips != null && trimmedTips.isNotEmpty
              ? trimmedTips
              : null,
          clearTips: trimmedTips == null || trimmedTips.isEmpty,
        );
      }).toList(growable: false);
      return w.copyWith(exercises: nextExercises);
    }).toList(growable: false);

    if (!changed) return false;

    _updateActiveProfile((p) => p.copyWith(workouts: nextWorkouts));
    return true;
  }

  WorkoutHistoryLog? finishActiveWorkout() {
    final workout = activeWorkout;
    if (workout == null || workout.exercises.isEmpty) return null;

    final completed = workout.exercises.where((ex) => ex.completed).length;
    final total = workout.exercises.length;
    final rawVolume = workout.exercises.fold<double>(
      0,
      (acc, ex) => ex.completed ? acc + (ex.weightKg * ex.sets) : acc,
    );

    final log = WorkoutHistoryLog(
      id: _createId('log'),
      workoutId: workout.id,
      workoutName: workout.name,
      completedAt: DateTime.now().toUtc().toIso8601String(),
      completedExercises: completed,
      totalExercises: total,
      totalVolumeLoadKg: (rawVolume * 10).round() / 10,
      exercisesSnapshot: workout.exercises
          .map(
            (ex) => WorkoutHistoryExerciseSnapshot(
              name: ex.name,
              muscleGroup: ex.muscleGroup,
              sets: ex.sets,
              reps: ex.reps,
              weightKg: ex.weightKg,
              completed: ex.completed,
            ),
          )
          .toList(growable: false),
    );

    final resetExercises = workout.exercises
        .map((ex) => ex.copyWith(completed: false))
        .toList(growable: false);

    _updateActiveProfile(
      (p) => p.copyWith(
        history: <WorkoutHistoryLog>[log, ...p.history],
        workouts: p.workouts
            .map(
              (w) => w.id == workout.id
                  ? w.copyWith(exercises: resetExercises)
                  : w,
            )
            .toList(growable: false),
      ),
    );
    return log;
  }

  String exportBackup() => _storage.exportStateJson(_state);

  ImportResult importBackup(String rawJson) {
    final result = _storage.importStateJson(rawJson);
    if (!result.ok || result.state == null) {
      return result;
    }
    _commit(result.state!);
    return result;
  }

  Future<bool> saveCurrentAsCustomBase() async {
    final saved = await _storage.saveCustomBase(_state);
    if (saved) {
      _hasCustomBase = true;
      notifyListeners();
    }
    return saved;
  }

  bool resetToBase() {
    final customBase = _storage.loadCustomBase();
    if (customBase != null) {
      _hasCustomBase = true;
      _commit(customBase);
      return true;
    }
    _hasCustomBase = false;
    _commit(_storage.createSeedState());
    return false;
  }

  void resetToSeed() {
    resetToBase();
  }

  Future<void> resetToFactoryDefault() async {
    await _storage.clearCustomBase();
    _hasCustomBase = false;
    _commit(_storage.createSeedState());
  }
}

class WorkoutScope extends InheritedNotifier<WorkoutProvider> {
  const WorkoutScope({
    super.key,
    required WorkoutProvider super.notifier,
    required super.child,
  });

  static WorkoutProvider of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<WorkoutScope>();
    assert(scope != null, 'WorkoutScope not found in widget tree');
    return scope!.notifier!;
  }
}
