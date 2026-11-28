import 'dart:convert';

import 'package:alert_simulator/main.dart';
import 'package:alert_simulator/src/missing_config_screen.dart';
import 'package:alert_simulator/src/simulator_client.dart';
import 'package:alert_simulator/src/simulator_config.dart';
import 'package:alert_simulator/src/simulator_controller.dart';
import 'package:alert_simulator/src/simulator_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'simulator_client_test.dart' show alertJson;

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  final config = SimulatorConfig(
    url: Uri.parse('https://abc.supabase.co'),
    serviceKey: 'sb_secret_123',
  );
  late int calls;

  Future<void> pumpSimulator(
    WidgetTester tester, {
    http.Response Function()? respond,
  }) async {
    calls = 0;
    tester.view
      ..physicalSize = const Size(1280, 720)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          simulatorConfigProvider.overrideWithValue(config),
          simulatorClientProvider.overrideWithValue(
            SimulatorClient(
              config,
              MockClient((_) async {
                calls++;
                return respond?.call() ??
                    http.Response(
                      jsonEncode({...alertJson, 'code': 'AL-${2730 + calls}'}),
                      200,
                    );
              }),
            ),
          ),
        ],
        child: const SimulatorApp(home: SimulatorScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts empty and says which project it writes to', (
    tester,
  ) async {
    await pumpSimulator(tester);

    expect(find.text('Todavía no creaste alertas'), findsOneWidget);
    expect(
      find.text('Conectado a abc.supabase.co con la clave de servicio'),
      findsOneWidget,
    );
  });

  testWidgets('«Generar 1 alerta» raises one and lists it', (tester) async {
    await pumpSimulator(tester);

    await tester.tap(find.text('Generar 1 alerta'));
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(find.text('AL-2731 · Elena Contreras Rojas'), findsOneWidget);
    expect(find.text('7 notificaciones'), findsOneWidget);
  });

  testWidgets('«Generar 5» raises five, newest first', (tester) async {
    await pumpSimulator(tester);

    await tester.tap(find.text('Generar 5'));
    await tester.pumpAndSettle();

    expect(calls, 5);
    expect(find.text('5 · las más recientes primero'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('AL-2735 · Elena Contreras Rojas')).dy,
      lessThan(
        tester.getTopLeft(find.text('AL-2731 · Elena Contreras Rojas')).dy,
      ),
    );
  });

  testWidgets('a failure explains itself and stops the automatic mode', (
    tester,
  ) async {
    await pumpSimulator(
      tester,
      respond: () => http.Response(
        jsonEncode({'code': 'PGRST202', 'message': 'not found'}),
        404,
      ),
    );

    await tester.tap(find.text('Iniciar automático'));
    await tester.pumpAndSettle();

    expect(find.text('La función no está en la base'), findsOneWidget);
    expect(find.text('Iniciar automático'), findsOneWidget);
    expect(find.text('Detener automático'), findsNothing);
  });

  testWidgets(
    'a reply it cannot read shows on screen, not only in the console',
    (tester) async {
      await pumpSimulator(
        tester,
        respond: () => http.Response(jsonEncode({'unexpected': true}), 200),
      );

      await tester.tap(find.text('Generar 1 alerta'));
      await tester.pumpAndSettle();

      expect(find.text('La base rechazó la alerta'), findsOneWidget);
      expect(find.textContaining('Respuesta inesperada'), findsOneWidget);
    },
  );

  testWidgets('the automatic mode raises one per interval until stopped', (
    tester,
  ) async {
    await pumpSimulator(tester);

    await tester.tap(find.text('1 min'));
    await tester.tap(find.text('Iniciar automático'));
    await tester.pumpAndSettle();
    expect(calls, 1);

    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(calls, 2);

    await tester.tap(find.text('Detener automático'));
    await tester.pump(const Duration(minutes: 3));
    await tester.pumpAndSettle();
    expect(calls, 2);
  });

  testWidgets('without the variables it says which ones and how', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: SimulatorApp(
          home: MissingConfigScreen(
            missing: ['SUPABASE_URL', 'SUPABASE_SERVICE_ROLE_KEY'],
          ),
        ),
      ),
    );

    expect(find.text('Falta configurar la conexión'), findsOneWidget);
    expect(
      find.textContaining('SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY'),
      findsOneWidget,
    );
  });
}
