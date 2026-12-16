enum AccentTheme {
  emerald,
  rose,
  sky,
  amber;

  String toJson() => name;

  static AccentTheme? tryParse(Object? value) {
    if (value is! String) return null;
    for (final theme in values) {
      if (theme.name == value) return theme;
    }
    return null;
  }
}

num serializeNumber(double value) => value % 1 == 0 ? value.toInt() : value;

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.sets,
    required this.reps,
    required this.weightKg,
    required this.completed,
    this.gifUrl,
    this.tips,
  });

  final String id;
  final String name;
  final String muscleGroup;
  final int sets;
  final String reps;
  final double weightKg;
  final bool completed;
  final String? gifUrl;
  final String? tips;

  String? get assetGifPath {
    final raw = gifUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.contains('://')) return null;
    if (raw.startsWith('assets/')) return raw;
    if (raw.startsWith('/gifs/')) return 'assets$raw';
    if (raw.startsWith('gifs/')) return 'assets/$raw';
    final normalized = raw.startsWith('/') ? raw.substring(1) : raw;
    return 'assets/gifs/$normalized';
  }

  Exercise copyWith({
    String? id,
    String? name,
    String? muscleGroup,
    int? sets,
    String? reps,
    double? weightKg,
    bool? completed,
    String? gifUrl,
    bool clearGifUrl = false,
    String? tips,
    bool clearTips = false,
  }) {
    return Exercise(
      id: id ?? this.id,
      name: name ?? this.name,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      sets: sets ?? this.sets,
      reps: reps ?? this.reps,
      weightKg: weightKg ?? this.weightKg,
      completed: completed ?? this.completed,
      gifUrl: clearGifUrl ? null : (gifUrl ?? this.gifUrl),
      tips: clearTips ? null : (tips ?? this.tips),
    );
  }

  factory Exercise.fromJson(Map<String, dynamic> json) {
    final gif = json['gifUrl'];
    final tipsVal = json['tips'];
    return Exercise(
      id: json['id'] as String,
      name: json['name'] as String,
      muscleGroup: json['muscleGroup'] as String,
      sets: (json['sets'] as num).round().clamp(1, 999),
      reps: json['reps'] as String,
      weightKg: (json['weightKg'] as num).toDouble(),
      completed: json['completed'] as bool,
      gifUrl: gif is String && gif.trim().isNotEmpty ? gif.trim() : null,
      tips: tipsVal is String && tipsVal.trim().isNotEmpty
          ? tipsVal.trim()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'name': name,
      'muscleGroup': muscleGroup,
      'sets': sets,
      'reps': reps,
      'weightKg': serializeNumber(weightKg),
      'completed': completed,
    };
    final gif = gifUrl?.trim();
    if (gif != null && gif.isNotEmpty) {
      map['gifUrl'] = gif;
    }
    final t = tips?.trim();
    if (t != null && t.isNotEmpty) {
      map['tips'] = t;
    }
    return map;
  }
}

class Workout {
  const Workout({
    required this.id,
    required this.name,
    this.description,
    required this.exercises,
  });

  final String id;
  final String name;
  final String? description;
  final List<Exercise> exercises;

  Workout copyWith({
    String? id,
    String? name,
    String? description,
    List<Exercise>? exercises,
  }) {
    return Workout(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      exercises: exercises ?? this.exercises,
    );
  }

  factory Workout.fromJson(Map<String, dynamic> json) {
    final desc = json['description'];
    final rawExercises = json['exercises'] as List<dynamic>;
    return Workout(
      id: json['id'] as String,
      name: json['name'] as String,
      description: desc is String && desc.trim().isNotEmpty ? desc.trim() : null,
      exercises: rawExercises
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'name': name,
      'exercises': exercises.map((e) => e.toJson()).toList(growable: false),
    };
    final desc = description?.trim();
    if (desc != null && desc.isNotEmpty) {
      map['description'] = desc;
    }
    return map;
  }
}

class WorkoutHistoryExerciseSnapshot {
  const WorkoutHistoryExerciseSnapshot({
    required this.name,
    required this.muscleGroup,
    required this.sets,
    required this.reps,
    required this.weightKg,
    required this.completed,
  });

  final String name;
  final String muscleGroup;
  final int sets;
  final String reps;
  final double weightKg;
  final bool completed;

  factory WorkoutHistoryExerciseSnapshot.fromJson(Map<String, dynamic> json) {
    return WorkoutHistoryExerciseSnapshot(
      name: json['name'] as String,
      muscleGroup: json['muscleGroup'] as String,
      sets: (json['sets'] as num).round(),
      reps: json['reps'] as String,
      weightKg: (json['weightKg'] as num).toDouble(),
      completed: json['completed'] as bool,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'muscleGroup': muscleGroup,
        'sets': sets,
        'reps': reps,
        'weightKg': serializeNumber(weightKg),
        'completed': completed,
      };
}

class WorkoutHistoryLog {
  const WorkoutHistoryLog({
    required this.id,
    required this.workoutId,
    required this.workoutName,
    required this.completedAt,
    required this.completedExercises,
    required this.totalExercises,
    required this.totalVolumeLoadKg,
    required this.exercisesSnapshot,
  });

  final String id;
  final String workoutId;
  final String workoutName;
  final String completedAt;
  final int completedExercises;
  final int totalExercises;
  final double totalVolumeLoadKg;
  final List<WorkoutHistoryExerciseSnapshot> exercisesSnapshot;

  factory WorkoutHistoryLog.fromJson(Map<String, dynamic> json) {
    final rawSnapshot = json['exercisesSnapshot'] as List<dynamic>;
    return WorkoutHistoryLog(
      id: json['id'] as String,
      workoutId: json['workoutId'] as String,
      workoutName: json['workoutName'] as String,
      completedAt: json['completedAt'] as String,
      completedExercises: (json['completedExercises'] as num).round(),
      totalExercises: (json['totalExercises'] as num).round(),
      totalVolumeLoadKg: (json['totalVolumeLoadKg'] as num).toDouble(),
      exercisesSnapshot: rawSnapshot
          .map(
            (e) => WorkoutHistoryExerciseSnapshot.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'workoutId': workoutId,
        'workoutName': workoutName,
        'completedAt': completedAt,
        'completedExercises': completedExercises,
        'totalExercises': totalExercises,
        'totalVolumeLoadKg': serializeNumber(totalVolumeLoadKg),
        'exercisesSnapshot':
            exercisesSnapshot.map((e) => e.toJson()).toList(growable: false),
      };
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.accent,
    required this.activeWorkoutId,
    required this.workouts,
    required this.history,
  });

  final String id;
  final String name;
  final AccentTheme accent;
  final String? activeWorkoutId;
  final List<Workout> workouts;
  final List<WorkoutHistoryLog> history;

  UserProfile copyWith({
    String? id,
    String? name,
    AccentTheme? accent,
    String? activeWorkoutId,
    bool clearActiveWorkout = false,
    List<Workout>? workouts,
    List<WorkoutHistoryLog>? history,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      accent: accent ?? this.accent,
      activeWorkoutId:
          clearActiveWorkout ? null : (activeWorkoutId ?? this.activeWorkoutId),
      workouts: workouts ?? this.workouts,
      history: history ?? this.history,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawWorkouts = json['workouts'] as List<dynamic>;
    final rawHistory = json['history'] as List<dynamic>;
    return UserProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      accent: AccentTheme.tryParse(json['accent']) ?? AccentTheme.emerald,
      activeWorkoutId: json['activeWorkoutId'] as String?,
      workouts: rawWorkouts
          .map((w) => Workout.fromJson(w as Map<String, dynamic>))
          .toList(growable: false),
      history: rawHistory
          .map((h) => WorkoutHistoryLog.fromJson(h as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'accent': accent.toJson(),
        'activeWorkoutId': activeWorkoutId,
        'workouts': workouts.map((w) => w.toJson()).toList(growable: false),
        'history': history.map((h) => h.toJson()).toList(growable: false),
      };
}

class AppState {
  const AppState({
    required this.schemaVersion,
    required this.activeProfileId,
    required this.updatedAt,
    required this.profiles,
  });

  final int schemaVersion;
  final String activeProfileId;
  final String updatedAt;
  final List<UserProfile> profiles;

  AppState copyWith({
    int? schemaVersion,
    String? activeProfileId,
    String? updatedAt,
    List<UserProfile>? profiles,
  }) {
    return AppState(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      activeProfileId: activeProfileId ?? this.activeProfileId,
      updatedAt: updatedAt ?? this.updatedAt,
      profiles: profiles ?? this.profiles,
    );
  }

  factory AppState.fromJson(Map<String, dynamic> json) {
    final rawProfiles = json['profiles'] as List<dynamic>;
    return AppState(
      schemaVersion: (json['schemaVersion'] as num).round(),
      activeProfileId: json['activeProfileId'] as String,
      updatedAt: json['updatedAt'] as String,
      profiles: rawProfiles
          .map((p) => UserProfile.fromJson(p as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'schemaVersion': schemaVersion,
        'activeProfileId': activeProfileId,
        'updatedAt': updatedAt,
        'profiles': profiles.map((p) => p.toJson()).toList(growable: false),
      };
}
