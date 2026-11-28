import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:monedasegura/core/theme/app_theme.dart';

import 'src/missing_config_screen.dart';
import 'src/package_assets.dart';
import 'src/simulator_config.dart';
import 'src/simulator_controller.dart';
import 'src/simulator_screen.dart';

/// Moneda Segura · alert simulator (HU-06, HU-16).
///
/// A local tool, apart from the app, that raises simulated AI alerts with
/// `simulate_ai_alert()`. It uses the service key, read from the environment when it
/// starts. See README.md.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'es';
  await initializeDateFormatting('es');
  await loadAppFont();

  final (:config, :missing) = SimulatorConfig.fromEnvironment(
    Platform.environment,
  );
  runApp(
    ProviderScope(
      overrides: [
        if (config != null) simulatorConfigProvider.overrideWithValue(config),
      ],
      child: SimulatorApp(
        home: config == null
            ? MissingConfigScreen(missing: missing)
            : const SimulatorScreen(),
      ),
    ),
  );
}

/// The app's theme and Spanish locale around [home].
class SimulatorApp extends StatelessWidget {
  const SimulatorApp({required this.home, super.key});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return DefaultAssetBundle(
      bundle: MonedaSeguraAssetBundle(),
      child: MaterialApp(
        title: 'Moneda Segura · Simulador de alertas',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: home,
      ),
    );
  }
}
