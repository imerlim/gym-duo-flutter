# GymDuo App (Flutter)

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.13.5-0175C2?logo=dart&logoColor=white)
![Offline-first](https://img.shields.io/badge/Offline--first-SharedPreferences-10b981)
![State](https://img.shields.io/badge/State-ChangeNotifier-6366f1)
![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20Desktop-444)

Mobile companion of **GymDuo**: a two-profile workout tracker built to keep working where gyms are at their worst for connectivity — basements, thick concrete walls and crowded Wi-Fi.

## The Problem: Offline-First in the Gym

Gym floors usually have weak or no signal. A tracker that needs a backend loses sets, weights and history exactly when you need them. GymDuo App therefore:

- Keeps **all state on-device** (no network calls, no accounts, no backend).
- Ships the **exercise catalog and every demo GIF as bundled assets**, so previews work in airplane mode.
- Keeps the **screen awake** during an active workout so you don't have to unlock with sweaty hands between sets.
- Uses a **versioned JSON schema shared with the GymDuo web app**, so data moves between web and mobile through plain export/import — no sync server required.

## Key Features

- **Isolated profiles with quick switching** — `UserProfile` objects (seeded with *Igor* and *Amanda*) each own their workouts, active workout and history. Switching is done from `ProfileAppBar`.
- **Workout tracking** (`WorkoutTab`) — progress bar, per-exercise completion checkbox, editable sets / reps (string, e.g. `8-12`) / weight in kg, and drag-and-drop reordering (`ReorderableListView` with a custom proxy decorator).
- **Bundled exercise catalog** — `ExercisePickerSheet` browses `assets/data/exercise_catalog.json` (entries with `id`, `name`, `muscleGroup`, `muscleSlug`, `region`, `equipment`, `gifUrl`) across 11 muscle groups, with animated GIF previews (`GifPreviewSheet`) and muscle icons (`MuscleAnatomyIcon`).
- **Exercise editing** — `ExerciseEditSheet` edits sets, reps, weight, tips and GIF.
- **History & volume load** — `HistoryTab` lists `WorkoutHistoryLog` entries, each storing completed/total exercises, `totalVolumeLoadKg` and a per-exercise snapshot.
- **Accent themes** — `AccentTheme` enum: `emerald`, `rose`, `sky`, `amber`, chosen via `AccentPalette`.
- **Screen wake lock** — `HomeScreen` toggles `WakelockPlus` while the workout tab is active; platform errors on unsupported targets are swallowed safely.
- **Export / import / reset** — `SettingsTab` exports and imports the full state as JSON (`StorageService.exportStateJson` / `importStateJson`) and can reset the local database.

## Web Compatibility (JSON Contract)

The state serialised by `StorageService` follows the same schema as the GymDuo web app; the settings screen states that export/import works without conversion.

```text
AppState            { schemaVersion: 1, activeProfileId, updatedAt (ISO 8601), profiles[] }
└─ UserProfile      { id, name, accent, activeWorkoutId?, workouts[], history[] }
   ├─ Workout       { id, name, description?, exercises[] }
   │  └─ Exercise   { id, name, muscleGroup, sets, reps, weightKg, completed, gifUrl?, tips? }
   └─ WorkoutHistoryLog { id, workoutId, workoutName, completedAt, completedExercises,
                          totalExercises, totalVolumeLoadKg, exercisesSnapshot[] }
      └─ WorkoutHistoryExerciseSnapshot { name, muscleGroup, sets, reps, weightKg, completed }
```

Storage keys (`SharedPreferences`): `gymduo:app-state:v1` (app state) and `gym_duo_custom_base_v1` (custom base templates). Imports are validated against `schemaVersion = 1`.

## Tech Stack & Architectural Decisions

| Concern | Choice | Rationale |
| --- | --- | --- |
| Framework | Flutter / Dart `^3.13.5` | Single codebase; platform folders for Android, iOS, web, Linux, macOS, Windows are present |
| State management | `ChangeNotifier` in `WorkoutProvider` | Small, dependency-free reactive state; every mutation persists through `StorageService` |
| Persistence | `shared_preferences ^2.5.6` | Whole `AppState` stored as one JSON blob: simple, atomic, trivially exportable |
| Data contract | Versioned JSON (`schemaVersion`) | Lossless web ↔ mobile transfer without a backend |
| Static content | Bundled `exercise_catalog.json` + GIFs | Zero network dependency in the gym |
| Screen awake | `wakelock_plus ^1.8.2` | Prevents screen sleep mid-workout |
| Icons | `lucide_icons_flutter ^4.0.5`, `cupertino_icons ^1.0.8` | Consistent iconography |
| Tooling | `flutter_lints ^6.0.0`, `flutter_launcher_icons ^0.14.4`, `flutter_test` | Linting, app icon generation, tests |

## Project Structure

```text
gym_duo_app/
├── assets/
│   ├── data/
│   │   └── exercise_catalog.json
│   ├── gifs/                      # abdomen, adutor-abdutor, antebraco, biceps, costas,
│   │                              # gluteos, ombros, panturrilhas, peito, pernas, triceps
│   └── icon/
│       ├── app_icon.png
│       └── app_icon_foreground.png
├── lib/
│   ├── main.dart
│   ├── models/
│   │   └── workout_models.dart
│   ├── providers/
│   │   └── workout_provider.dart
│   ├── screens/
│   │   ├── history_tab.dart
│   │   ├── home_screen.dart
│   │   ├── settings_tab.dart
│   │   └── workout_tab.dart
│   ├── services/
│   │   └── storage_service.dart
│   └── widgets/
│       ├── accent_palette.dart
│       ├── exercise_card.dart
│       ├── exercise_edit_sheet.dart
│       ├── exercise_picker_sheet.dart
│       ├── gif_preview_sheet.dart
│       ├── muscle_anatomy_icon.dart
│       └── profile_app_bar.dart
├── android/  ios/  linux/  macos/  windows/  web/
└── pubspec.yaml
```

## Getting Started

Prerequisites: Flutter SDK with Dart `^3.13.5`.

```bash
git clone <repository-url>
cd gym_duo_app
flutter pub get
flutter run                 # pick a connected device or emulator
```

Regenerate launcher icons (configured via `flutter_launcher_icons`):

```bash
dart run flutter_launcher_icons
```

Quality checks:

```bash
flutter analyze
flutter test
```

Release build example (Android):

```bash
flutter build apk --release
```

## Moving Data Between Web and Mobile

1. In the GymDuo web app, export the state as JSON.
2. In the app, open **Settings** and import the file (or export from the app and import in the web app).
3. Data is validated against `schemaVersion = 1` before replacing local state.
