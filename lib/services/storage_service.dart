import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/workout_models.dart';

const String storageKey = 'gymduo:app-state:v1';
const String customBaseStorageKey = 'gym_duo_custom_base_v1';
const int schemaVersion = 1;

String? normalizeGifUrl(Object? raw) {
  if (raw is! String) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('/gifs/')) return 'assets$trimmed';
  if (trimmed.startsWith('gifs/')) return 'assets/$trimmed';
  return trimmed;
}

class ImportResult {
  const ImportResult._({required this.ok, this.state, this.error});

  const ImportResult.success(AppState state)
      : this._(ok: true, state: state);

  const ImportResult.failure(String error)
      : this._(ok: false, error: error);

  final bool ok;
  final AppState? state;
  final String? error;
}

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  AppState createSeedState() {
    return AppState(
      schemaVersion: schemaVersion,
      activeProfileId: 'igor',
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      profiles: <UserProfile>[
        UserProfile(
          id: 'igor',
          name: 'Igor',
          accent: AccentTheme.emerald,
          activeWorkoutId: 'igor-treino-a1',
          workouts: _buildIgorWorkouts(),
          history: const <WorkoutHistoryLog>[],
        ),
        UserProfile(
          id: 'amanda',
          name: 'Amanda',
          accent: AccentTheme.rose,
          activeWorkoutId: 'amanda-treino-a1',
          workouts: _buildAmandaWorkouts(),
          history: const <WorkoutHistoryLog>[],
        ),
      ],
    );
  }

  AppState createResetState() => loadCustomBase() ?? createSeedState();

  AppState? loadCustomBase() {
    try {
      final raw = _prefs.getString(customBaseStorageKey);
      if (raw == null || raw.isEmpty) return null;
      final parsed = jsonDecode(raw);
      return _validateAndNormalizeState(parsed);
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveCustomBase(AppState state) async {
    try {
      final payload = state.copyWith(
        schemaVersion: schemaVersion,
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      );
      return await _prefs.setString(
        customBaseStorageKey,
        jsonEncode(payload.toJson()),
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> clearCustomBase() async {
    try {
      await _prefs.remove(customBaseStorageKey);
    } catch (_) {
      // Ignore persistence failures gracefully
    }
  }

  AppState loadState() {
    try {
      final raw = _prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) {
        final resetState = createResetState();
        unawaited(saveState(resetState));
        return resetState;
      }

      final parsed = jsonDecode(raw);
      final normalized = _validateAndNormalizeState(parsed);
      if (normalized == null) {
        final resetState = createResetState();
        unawaited(saveState(resetState));
        return resetState;
      }

      return normalized;
    } catch (_) {
      final resetState = createResetState();
      unawaited(saveState(resetState));
      return resetState;
    }
  }

  Future<void> saveState(AppState state) async {
    try {
      final payload = state.copyWith(
        schemaVersion: schemaVersion,
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      );
      await _prefs.setString(storageKey, jsonEncode(payload.toJson()));
    } catch (_) {
      // Ignore persistence failures gracefully
    }
  }

  String exportStateJson(AppState state) {
    final payload = state.copyWith(
      schemaVersion: schemaVersion,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    return const JsonEncoder.withIndent('  ').convert(payload.toJson());
  }

  ImportResult importStateJson(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const ImportResult.failure(
        'Cole um JSON válido antes de importar.',
      );
    }

    try {
      final parsed = jsonDecode(trimmed);
      final normalized = _validateAndNormalizeState(parsed);
      if (normalized == null) {
        return const ImportResult.failure(
          'Estrutura JSON inválida. Verifique perfis, treinos e exercícios.',
        );
      }
      return ImportResult.success(normalized);
    } catch (_) {
      return const ImportResult.failure(
        'JSON malformado. Não foi possível ler.',
      );
    }
  }

  Future<AppState> resetStorage() async {
    final resetState = createResetState();
    await saveState(resetState);
    return resetState;
  }

  List<Workout> _buildIgorWorkouts() {
    return const <Workout>[
      Workout(
        id: 'igor-treino-a1',
        name: 'Treino A1 - Superior',
        description: 'Foco Peito Reto e Espessura',
        exercises: <Exercise>[
          Exercise(
            id: 'igor-a1-supino-reto',
            name: 'Supino Reto com Halteres ou Máquina',
            muscleGroup: 'Peito',
            sets: 4,
            reps: '8-10',
            weightKg: 24,
            completed: false,
            gifUrl: 'assets/gifs/peito/dumbbell-bench-press.gif',
            tips:
                'Descanso: 2m. Escápulas fechadas (peito estufado) e descida controlada por 2s antes de empurrar. Exercício principal do dia.',
          ),
          Exercise(
            id: 'igor-a1-crucifixo-maquina',
            name: 'Crucifixo na Máquina (Peck Deck / Voador)',
            muscleGroup: 'Peito',
            sets: 3,
            reps: '10-12',
            weightKg: 40,
            completed: false,
            gifUrl: 'assets/gifs/peito/lever-seated-fly.gif',
            tips:
                'Descanso: 90s. Escápulas fechadas, descida controlada por 2s e foco na contração máxima no meio.',
          ),
          Exercise(
            id: 'igor-a1-puxada-alta-aberta',
            name: 'Puxada Alta na Polia (Pegada Aberta)',
            muscleGroup: 'Costas',
            sets: 3,
            reps: '10-12',
            weightKg: 50,
            completed: false,
            gifUrl: 'assets/gifs/costas/cable-lat-pulldown-full-range-of-motion.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'igor-a1-remada-baixa-triangulo',
            name: 'Remada Baixa com Triângulo',
            muscleGroup: 'Costas',
            sets: 3,
            reps: '10-12',
            weightKg: 45,
            completed: false,
            gifUrl: 'assets/gifs/costas/cable-low-seated-row.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'igor-a1-elevacao-lateral',
            name: 'Elevação Lateral com Halteres',
            muscleGroup: 'Ombros',
            sets: 3,
            reps: '12-15',
            weightKg: 10,
            completed: false,
            gifUrl: 'assets/gifs/ombros/dumbbell-lateral-raise.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'igor-a1-triceps-pulley',
            name: 'Tríceps Pulley (Barra ou Corda)',
            muscleGroup: 'Tríceps',
            sets: 3,
            reps: '10-12',
            weightKg: 25,
            completed: false,
            gifUrl: 'assets/gifs/triceps/cable-pushdown.gif',
            tips: 'Descanso: 60s.',
          ),
        ],
      ),
      Workout(
        id: 'igor-treino-b1',
        name: 'Treino B1 - Inferior',
        description: 'Base Completa',
        exercises: <Exercise>[
          Exercise(
            id: 'igor-b1-agachamento-livre',
            name: 'Agachamento Livre ou no Smith',
            muscleGroup: 'Quadríceps / Glúteos',
            sets: 3,
            reps: '8-10',
            weightKg: 60,
            completed: false,
            gifUrl: 'assets/gifs/gluteos/barbell-full-squat.gif',
            tips: 'Descanso: 2m.',
          ),
          Exercise(
            id: 'igor-b1-leg-press-45',
            name: 'Leg Press 45°',
            muscleGroup: 'Quadríceps / Glúteos',
            sets: 3,
            reps: '10-12',
            weightKg: 140,
            completed: false,
            gifUrl: 'assets/gifs/gluteos/sled-45-leg-press.gif',
            tips: 'Descanso: 2m.',
          ),
          Exercise(
            id: 'igor-b1-mesa-flexora',
            name: 'Mesa Flexora',
            muscleGroup: 'Posterior de Coxa',
            sets: 3,
            reps: '10-12',
            weightKg: 40,
            completed: false,
            gifUrl: 'assets/gifs/pernas/lever-lying-leg-curl.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'igor-b1-cadeira-extensora',
            name: 'Cadeira Extensora',
            muscleGroup: 'Quadríceps',
            sets: 3,
            reps: '12-15',
            weightKg: 45,
            completed: false,
            gifUrl: 'assets/gifs/pernas/lever-leg-extension.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'igor-b1-cadeira-adutora',
            name: 'Cadeira Adutora',
            muscleGroup: 'Adutores',
            sets: 3,
            reps: '12-15',
            weightKg: 45,
            completed: false,
            gifUrl: 'assets/gifs/adutor-abdutor/lever-seated-hip-adduction.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'igor-b1-panturrilha-leg-press',
            name: 'Panturrilha no Leg Press 45°',
            muscleGroup: 'Panturrilha',
            sets: 4,
            reps: '12-15',
            weightKg: 80,
            completed: false,
            gifUrl: 'assets/gifs/panturrilhas/sled-45-calf-press.gif',
            tips: 'Descanso: 60s.',
          ),
        ],
      ),
      Workout(
        id: 'igor-treino-a2',
        name: 'Treino A2 - Superior',
        description: 'Foco Peito Superior / Clavicular',
        exercises: <Exercise>[
          Exercise(
            id: 'igor-a2-supino-inclinado',
            name: 'Supino Inclinado com Halteres ou Máquina (30° a 45°)',
            muscleGroup: 'Peito Superior',
            sets: 4,
            reps: '8-10',
            weightKg: 20,
            completed: false,
            gifUrl: 'assets/gifs/peito/dumbbell-incline-bench-press.gif',
            tips:
                'Descanso: 2m. Escápulas fechadas, descida controlada por 2s. Foco no volume da parte alta do peito.',
          ),
          Exercise(
            id: 'igor-a2-crossover-polia-alta',
            name: 'Crossover na Polia Alta (Polia de cima para baixo)',
            muscleGroup: 'Peito Inferior',
            sets: 3,
            reps: '10-12',
            weightKg: 15,
            completed: false,
            gifUrl: 'assets/gifs/peito/cable-cross-over-variation.gif',
            tips:
                'Descanso: 90s. Escápulas fechadas, controle de 2s. Foco na porção inferior e contorno do peitoral.',
          ),
          Exercise(
            id: 'igor-a2-remada-curvada',
            name: 'Remada Curvada ou Máquina Articulada',
            muscleGroup: 'Costas',
            sets: 3,
            reps: '10-12',
            weightKg: 45,
            completed: false,
            gifUrl: 'assets/gifs/costas/barbell-bent-over-row.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'igor-a2-desenvolvimento-halteres',
            name: 'Desenvolvimento de Ombros com Halteres',
            muscleGroup: 'Ombros',
            sets: 3,
            reps: '10-12',
            weightKg: 14,
            completed: false,
            gifUrl: 'assets/gifs/ombros/dumbbell-seated-shoulder-press.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'igor-a2-rosca-direta',
            name: 'Rosca Direta (Barra W ou Halteres)',
            muscleGroup: 'Bíceps',
            sets: 3,
            reps: '10-12',
            weightKg: 20,
            completed: false,
            gifUrl: 'assets/gifs/biceps/ez-barbell-curl.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'igor-a2-triceps-frances',
            name: 'Tríceps Francês ou Testa',
            muscleGroup: 'Tríceps',
            sets: 3,
            reps: '10-12',
            weightKg: 18,
            completed: false,
            gifUrl: 'assets/gifs/triceps/barbell-lying-close-grip-triceps-extension.gif',
            tips: 'Descanso: 60s.',
          ),
        ],
      ),
      Workout(
        id: 'igor-treino-b2',
        name: 'Treino B2 - Inferior',
        description: 'Posterior e Estabilidade',
        exercises: <Exercise>[
          Exercise(
            id: 'igor-b2-stiff',
            name: 'Stiff com Halteres ou Barra',
            muscleGroup: 'Posterior de Coxa / Glúteos',
            sets: 3,
            reps: '8-10',
            weightKg: 40,
            completed: false,
            gifUrl: 'assets/gifs/pernas/barbell-straight-leg-deadlift.gif',
            tips: 'Descanso: 2m.',
          ),
          Exercise(
            id: 'igor-b2-leg-press-45',
            name: 'Leg Press 45° (Pés na largura dos ombros)',
            muscleGroup: 'Quadríceps / Glúteos',
            sets: 3,
            reps: '10-12',
            weightKg: 130,
            completed: false,
            gifUrl: 'assets/gifs/gluteos/sled-45-leg-press.gif',
            tips: 'Descanso: 2m.',
          ),
          Exercise(
            id: 'igor-b2-cadeira-flexora',
            name: 'Cadeira Flexora (Sentada)',
            muscleGroup: 'Posterior de Coxa',
            sets: 3,
            reps: '10-12',
            weightKg: 40,
            completed: false,
            gifUrl: 'assets/gifs/pernas/lever-seated-leg-curl.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'igor-b2-cadeira-extensora',
            name: 'Cadeira Extensora',
            muscleGroup: 'Quadríceps',
            sets: 3,
            reps: '12-15',
            weightKg: 45,
            completed: false,
            gifUrl: 'assets/gifs/pernas/lever-leg-extension.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'igor-b2-panturrilha-sentada',
            name: 'Panturrilha Sentada (Gêmeos)',
            muscleGroup: 'Panturrilha',
            sets: 4,
            reps: '15',
            weightKg: 40,
            completed: false,
            gifUrl: 'assets/gifs/panturrilhas/lever-seated-calf-raise.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'igor-b2-abdominal-supra-prancha',
            name: 'Abdominal Supra ou Prancha',
            muscleGroup: 'Abdômen / Core',
            sets: 3,
            reps: '15 reps ou 40s',
            weightKg: 0,
            completed: false,
            gifUrl: 'assets/gifs/abdomen/crunch-floor.gif',
            tips: 'Descanso: 60s.',
          ),
        ],
      ),
    ];
  }

  List<Workout> _buildAmandaWorkouts() {
    return const <Workout>[
      Workout(
        id: 'amanda-treino-a1',
        name: 'Treino A1 - Superior',
        description: 'Postura, Costas e Braços',
        exercises: <Exercise>[
          Exercise(
            id: 'amanda-a1-puxada-alta-frente',
            name: 'Puxada Alta na Polia (Frente)',
            muscleGroup: 'Costas',
            sets: 3,
            reps: '10-12',
            weightKg: 25,
            completed: false,
            gifUrl: 'assets/gifs/costas/cable-bar-lateral-pulldown.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'amanda-a1-supino-maquina',
            name: 'Supino Máquina ou com Halteres',
            muscleGroup: 'Peito',
            sets: 3,
            reps: '10-12',
            weightKg: 14,
            completed: false,
            gifUrl: 'assets/gifs/peito/lever-chest-press.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'amanda-a1-remada-baixa-triangulo',
            name: 'Remada Baixa com Triângulo',
            muscleGroup: 'Costas',
            sets: 3,
            reps: '10-12',
            weightKg: 25,
            completed: false,
            gifUrl: 'assets/gifs/costas/cable-low-seated-row.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'amanda-a1-elevacao-lateral',
            name: 'Elevação Lateral com Halteres',
            muscleGroup: 'Ombros',
            sets: 3,
            reps: '12-15',
            weightKg: 4,
            completed: false,
            gifUrl: 'assets/gifs/ombros/dumbbell-lateral-raise.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'amanda-a1-triceps-pulley-corda',
            name: 'Tríceps Pulley (Corda)',
            muscleGroup: 'Tríceps',
            sets: 3,
            reps: '12-15',
            weightKg: 15,
            completed: false,
            gifUrl: 'assets/gifs/triceps/cable-pushdown-with-rope-attachment.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'amanda-a1-abdominal-supra',
            name: 'Abdominal Supra no Colchonete',
            muscleGroup: 'Abdômen / Core',
            sets: 3,
            reps: '15',
            weightKg: 0,
            completed: false,
            gifUrl: 'assets/gifs/abdomen/crunch-floor.gif',
            tips: 'Descanso: 60s.',
          ),
        ],
      ),
      Workout(
        id: 'amanda-treino-b1',
        name: 'Treino B1 - Inferior',
        description: 'Foco Glúteo Máximo e Empinar',
        exercises: <Exercise>[
          Exercise(
            id: 'amanda-b1-elevacao-pelvica',
            name: 'Elevação Pélvica (Máquina ou Barra)',
            muscleGroup: 'Glúteos',
            sets: 4,
            reps: '8-12',
            weightKg: 60,
            completed: false,
            gifUrl: 'assets/gifs/gluteos/barbell-glute-bridge-two-legs-on-bench-male.gif',
            tips: 'Descanso: 2m. Segure 1 segundo contraindo no topo.',
          ),
          Exercise(
            id: 'amanda-b1-leg-press-45-pes-altos',
            name: 'Leg Press 45° (Pés mais altos na plataforma)',
            muscleGroup: 'Glúteos / Posterior',
            sets: 3,
            reps: '10-12',
            weightKg: 80,
            completed: false,
            gifUrl: 'assets/gifs/gluteos/sled-45-leg-wide-press.gif',
            tips: 'Descanso: 2m. Pés altos recrutam mais glúteo e posterior.',
          ),
          Exercise(
            id: 'amanda-b1-mesa-flexora',
            name: 'Mesa Flexora',
            muscleGroup: 'Posterior de Coxa',
            sets: 3,
            reps: '10-12',
            weightKg: 25,
            completed: false,
            gifUrl: 'assets/gifs/pernas/lever-lying-leg-curl.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'amanda-b1-cadeira-abdutora',
            name: 'Cadeira Abdutora',
            muscleGroup: 'Glúteo Médio / Abdutores',
            sets: 3,
            reps: '15',
            weightKg: 35,
            completed: false,
            gifUrl: 'assets/gifs/adutor-abdutor/lever-seated-hip-abduction.gif',
            tips: 'Descanso: 60s. Tronco levemente inclinado para frente.',
          ),
          Exercise(
            id: 'amanda-b1-cadeira-extensora',
            name: 'Cadeira Extensora',
            muscleGroup: 'Quadríceps',
            sets: 3,
            reps: '12-15',
            weightKg: 25,
            completed: false,
            gifUrl: 'assets/gifs/pernas/lever-leg-extension.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'amanda-b1-panturrilha-leg-press',
            name: 'Panturrilha no Leg Press 45°',
            muscleGroup: 'Panturrilha',
            sets: 3,
            reps: '15',
            weightKg: 40,
            completed: false,
            gifUrl: 'assets/gifs/panturrilhas/sled-45-calf-press.gif',
            tips: 'Descanso: 60s.',
          ),
        ],
      ),
      Workout(
        id: 'amanda-treino-a2',
        name: 'Treino A2 - Superior',
        description: 'Ombros, Costas e Core',
        exercises: <Exercise>[
          Exercise(
            id: 'amanda-a2-remada-maquina',
            name: 'Remada Máquina ou Unilateral com Halter',
            muscleGroup: 'Costas',
            sets: 3,
            reps: '10-12',
            weightKg: 20,
            completed: false,
            gifUrl: 'assets/gifs/costas/dumbbell-bent-over-row.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'amanda-a2-desenvolvimento-halteres',
            name: 'Desenvolvimento de Ombros com Halteres',
            muscleGroup: 'Ombros',
            sets: 3,
            reps: '10-12',
            weightKg: 6,
            completed: false,
            gifUrl: 'assets/gifs/ombros/dumbbell-seated-shoulder-press.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'amanda-a2-puxada-alta-supinada',
            name: 'Puxada Alta Supinada (Palmas para você)',
            muscleGroup: 'Costas / Bíceps',
            sets: 3,
            reps: '10-12',
            weightKg: 25,
            completed: false,
            gifUrl: 'assets/gifs/costas/cable-underhand-pulldown.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'amanda-a2-crucifixo-maquina',
            name: 'Crucifixo na Máquina (Peck Deck)',
            muscleGroup: 'Peito',
            sets: 3,
            reps: '12-15',
            weightKg: 20,
            completed: false,
            gifUrl: 'assets/gifs/peito/lever-seated-fly.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'amanda-a2-rosca-alternada',
            name: 'Rosca Alternada com Halteres',
            muscleGroup: 'Bíceps',
            sets: 3,
            reps: '12',
            weightKg: 5,
            completed: false,
            gifUrl: 'assets/gifs/biceps/dumbbell-alternate-biceps-curl.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'amanda-a2-prancha-isometrica',
            name: 'Prancha Isométrica',
            muscleGroup: 'Core / Abdômen',
            sets: 3,
            reps: '30-45s',
            weightKg: 0,
            completed: false,
            gifUrl: 'assets/gifs/abdomen/weighted-front-plank.gif',
            tips: 'Descanso: 60s.',
          ),
        ],
      ),
      Workout(
        id: 'amanda-treino-b2',
        name: 'Treino B2 - Inferior',
        description: 'Foco Glúteo Unilateral e Lateral',
        exercises: <Exercise>[
          Exercise(
            id: 'amanda-b2-agachamento-bulgaro',
            name: 'Agachamento Búlgaro com Halteres (ou Afundo no Smith)',
            muscleGroup: 'Glúteos / Quadríceps',
            sets: 3,
            reps: '8-10 cada perna',
            weightKg: 10,
            completed: false,
            gifUrl: 'assets/gifs/pernas/dumbbell-single-leg-split-squat.gif',
            tips: 'Descanso: 90s. Passo ligeiramente longo para focar no glúteo.',
          ),
          Exercise(
            id: 'amanda-b2-elevacao-pelvica',
            name: 'Elevação Pélvica (Máquina ou Barra)',
            muscleGroup: 'Glúteos',
            sets: 3,
            reps: '10-12',
            weightKg: 60,
            completed: false,
            gifUrl: 'assets/gifs/gluteos/barbell-glute-bridge-two-legs-on-bench-male.gif',
            tips: 'Descanso: 2m.',
          ),
          Exercise(
            id: 'amanda-b2-cadeira-flexora',
            name: 'Cadeira Flexora (Sentada)',
            muscleGroup: 'Posterior de Coxa',
            sets: 3,
            reps: '10-12',
            weightKg: 25,
            completed: false,
            gifUrl: 'assets/gifs/pernas/lever-seated-leg-curl.gif',
            tips: 'Descanso: 90s.',
          ),
          Exercise(
            id: 'amanda-b2-gluteo-polia',
            name: 'Glúteo na Polia (Coice no Cabo) ou Máquina de Glúteo',
            muscleGroup: 'Glúteos',
            sets: 3,
            reps: '12-15 cada perna',
            weightKg: 15,
            completed: false,
            gifUrl: 'assets/gifs/gluteos/cable-standing-hip-extension.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'amanda-b2-cadeira-abdutora',
            name: 'Cadeira Abdutora',
            muscleGroup: 'Glúteo Médio / Abdutores',
            sets: 3,
            reps: '15',
            weightKg: 35,
            completed: false,
            gifUrl: 'assets/gifs/adutor-abdutor/lever-seated-hip-abduction.gif',
            tips: 'Descanso: 60s.',
          ),
          Exercise(
            id: 'amanda-b2-panturrilha-sentada',
            name: 'Panturrilha Sentada (Gêmeos)',
            muscleGroup: 'Panturrilha',
            sets: 3,
            reps: '15',
            weightKg: 20,
            completed: false,
            gifUrl: 'assets/gifs/panturrilhas/lever-seated-calf-raise.gif',
            tips: 'Descanso: 60s.',
          ),
        ],
      ),
    ];
  }

  bool _isFiniteNum(Object? value) =>
      value is num && value.isFinite;

  Exercise? _normalizeExercise(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final name = raw['name'];
    final muscleGroup = raw['muscleGroup'];
    final sets = raw['sets'];
    final reps = raw['reps'];
    final weightKg = raw['weightKg'];
    final completed = raw['completed'];

    if (id is! String ||
        name is! String ||
        muscleGroup is! String ||
        !_isFiniteNum(sets) ||
        reps is! String ||
        !_isFiniteNum(weightKg) ||
        completed is! bool) {
      return null;
    }

    final normalizedSets = (sets as num).round();
    final normalizedWeight = (weightKg as num).toDouble();
    final gifRaw = raw['gifUrl'];
    final tipsRaw = raw['tips'];

    return Exercise(
      id: id,
      name: name,
      muscleGroup: muscleGroup,
      sets: normalizedSets < 1 ? 1 : normalizedSets,
      reps: reps,
      weightKg: normalizedWeight < 0 ? 0 : normalizedWeight,
      completed: completed,
      gifUrl: normalizeGifUrl(gifRaw),
      tips: tipsRaw is String && tipsRaw.trim().isNotEmpty
          ? tipsRaw.trim()
          : null,
    );
  }

  Workout? _normalizeWorkout(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final name = raw['name'];
    final rawExercises = raw['exercises'];
    if (id is! String || name is! String || rawExercises is! List) {
      return null;
    }

    final exercises = <Exercise>[];
    for (final item in rawExercises) {
      final normalized = _normalizeExercise(item);
      if (normalized == null) return null;
      exercises.add(normalized);
    }

    final descRaw = raw['description'];
    return Workout(
      id: id,
      name: name,
      description: descRaw is String && descRaw.trim().isNotEmpty
          ? descRaw.trim()
          : null,
      exercises: exercises,
    );
  }

  WorkoutHistoryExerciseSnapshot? _normalizeSnapshot(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final name = raw['name'];
    final muscleGroup = raw['muscleGroup'];
    final sets = raw['sets'];
    final reps = raw['reps'];
    final weightKg = raw['weightKg'];
    final completed = raw['completed'];

    if (name is! String ||
        muscleGroup is! String ||
        !_isFiniteNum(sets) ||
        reps is! String ||
        !_isFiniteNum(weightKg) ||
        completed is! bool) {
      return null;
    }

    return WorkoutHistoryExerciseSnapshot(
      name: name,
      muscleGroup: muscleGroup,
      sets: (sets as num).round(),
      reps: reps,
      weightKg: (weightKg as num).toDouble(),
      completed: completed,
    );
  }

  WorkoutHistoryLog? _normalizeHistoryLog(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final workoutId = raw['workoutId'];
    final workoutName = raw['workoutName'];
    final completedAt = raw['completedAt'];
    final completedExercises = raw['completedExercises'];
    final totalExercises = raw['totalExercises'];
    final totalVolumeLoadKg = raw['totalVolumeLoadKg'];
    final rawSnapshots = raw['exercisesSnapshot'];

    if (id is! String ||
        workoutId is! String ||
        workoutName is! String ||
        completedAt is! String ||
        !_isFiniteNum(completedExercises) ||
        !_isFiniteNum(totalExercises) ||
        !_isFiniteNum(totalVolumeLoadKg) ||
        rawSnapshots is! List) {
      return null;
    }

    final snapshots = <WorkoutHistoryExerciseSnapshot>[];
    for (final item in rawSnapshots) {
      final normalized = _normalizeSnapshot(item);
      if (normalized == null) return null;
      snapshots.add(normalized);
    }

    return WorkoutHistoryLog(
      id: id,
      workoutId: workoutId,
      workoutName: workoutName,
      completedAt: completedAt,
      completedExercises: (completedExercises as num).round(),
      totalExercises: (totalExercises as num).round(),
      totalVolumeLoadKg: (totalVolumeLoadKg as num).toDouble(),
      exercisesSnapshot: snapshots,
    );
  }

  UserProfile? _normalizeProfile(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final name = raw['name'];
    final accent = AccentTheme.tryParse(raw['accent']);
    final rawWorkouts = raw['workouts'];
    final rawHistory = raw['history'];

    if (id is! String ||
        name is! String ||
        accent == null ||
        rawWorkouts is! List ||
        rawHistory is! List) {
      return null;
    }

    final workouts = <Workout>[];
    for (final item in rawWorkouts) {
      final normalized = _normalizeWorkout(item);
      if (normalized == null) return null;
      workouts.add(normalized);
    }

    final history = <WorkoutHistoryLog>[];
    for (final item in rawHistory) {
      final normalized = _normalizeHistoryLog(item);
      if (normalized == null) return null;
      history.add(normalized);
    }

    final rawActiveWorkoutId = raw['activeWorkoutId'];
    final hasActiveWorkout = rawActiveWorkoutId is String &&
        workouts.any((w) => w.id == rawActiveWorkoutId);

    return UserProfile(
      id: id,
      name: name,
      accent: accent,
      activeWorkoutId: hasActiveWorkout
          ? rawActiveWorkoutId
          : (workouts.isNotEmpty ? workouts.first.id : null),
      workouts: workouts,
      history: history,
    );
  }

  AppState? _validateAndNormalizeState(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final rawProfiles = raw['profiles'];
    if (rawProfiles is! List || rawProfiles.isEmpty) return null;

    final profiles = <UserProfile>[];
    for (final item in rawProfiles) {
      final normalized = _normalizeProfile(item);
      if (normalized == null) return null;
      profiles.add(normalized);
    }

    final requestedActiveId = raw['activeProfileId'];
    final activeProfile = profiles.firstWhere(
      (p) => p.id == requestedActiveId,
      orElse: () => profiles.first,
    );

    final updatedAt = raw['updatedAt'];
    return AppState(
      schemaVersion: schemaVersion,
      activeProfileId: activeProfile.id,
      updatedAt: updatedAt is String
          ? updatedAt
          : DateTime.now().toUtc().toIso8601String(),
      profiles: profiles,
    );
  }
}
