import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/workout_provider.dart';
import 'screens/home_screen.dart';
import 'services/storage_service.dart';
import 'widgets/accent_palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);
  final provider = WorkoutProvider(storage);
  runApp(GymDuoApp(provider: provider));
}

class GymDuoApp extends StatelessWidget {
  const GymDuoApp({
    super.key,
    required this.provider,
  });

  final WorkoutProvider provider;

  @override
  Widget build(BuildContext context) {
    return WorkoutScope(
      notifier: provider,
      child: ListenableBuilder(
        listenable: provider,
        builder: (context, _) {
          final palette =
              AccentPalette.fromTheme(provider.activeProfile.accent);
          return MaterialApp(
            title: 'GymDuo',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.dark,
              useMaterial3: true,
              scaffoldBackgroundColor: AppColors.background,
              cardColor: AppColors.card,
              colorScheme: ColorScheme.dark(
                primary: palette.primary,
                secondary: palette.primary,
                surface: AppColors.card,
                onPrimary: palette.onPrimary,
                onSurface: AppColors.textPrimary,
              ),
              snackBarTheme: const SnackBarThemeData(
                backgroundColor: AppColors.card,
                contentTextStyle: TextStyle(color: AppColors.textPrimary),
              ),
            ),
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
