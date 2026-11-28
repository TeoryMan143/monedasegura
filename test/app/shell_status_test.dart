import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:monedasegura/app/app.dart';
import 'package:monedasegura/app/shell/side_menu.dart';
import 'package:monedasegura/core/catalogs/catalog_repository.dart';
import 'package:monedasegura/core/catalogs/fake_catalog_repository.dart';
import 'package:monedasegura/core/local_writes/local_writes_store.dart';
import 'package:monedasegura/core/realtime/connection_status.dart';
import 'package:monedasegura/core/realtime/fake_realtime_service.dart';
import 'package:monedasegura/core/realtime/realtime_service.dart';
import 'package:monedasegura/core/theme/app_theme.dart';
import 'package:monedasegura/features/alerts/data/alerts_repository.dart';
import 'package:monedasegura/features/alerts/presentation/controllers/alerts_providers.dart';
import 'package:monedasegura/features/auth/data/auth_repository.dart';
import 'package:monedasegura/features/auth/data/fake_auth_repository.dart';
import 'package:monedasegura/features/auth/presentation/controllers/session_controller.dart';
import 'package:monedasegura/features/notifications/data/notifications_repository.dart';
import 'package:monedasegura/features/transactions/data/fake_transactions_repository.dart';
import 'package:monedasegura/features/transactions/data/transactions_repository.dart';

import '../helpers/fake_realtime.dart';
import '../helpers/shell_overrides.dart' show FakeNotificationsRepository;

class _MockAlertsRepository extends Mock implements AlertsRepository {}

/// The shell reacts to the real channel (HU-16): the connection indicator of the top bar
/// and the pending alerts counter of the side menu (HU-06).
void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    final font = FontLoader(AppText.fontFamily);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    }
    await font.load();
  });

  late FakeRealtimeService realtime;

  /// What the database answers when the menu counts the pending alerts.
  late int pending;

  Future<void> pumpShell(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1280, 720)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    realtime = fakeRealtime();
    final alerts = _MockAlertsRepository();
    when(() => alerts.countPending()).thenAnswer((_) async => pending);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isSignedInProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWith((ref) => FakeAuthRepository()),
          notificationsRepositoryProvider.overrideWithValue(
            FakeNotificationsRepository(),
          ),
          // An empty list: these tests look at the shell, not at A-01.
          transactionsRepositoryProvider.overrideWithValue(
            FakeTransactionsRepository(LocalWritesStore(), rows: const []),
          ),
          catalogRepositoryProvider.overrideWithValue(FakeCatalogRepository()),
          alertsRepositoryProvider.overrideWithValue(alerts),
          realtimeServiceProvider.overrideWithValue(realtime),
        ],
        child: const MonedaSeguraApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder inMenu(Finder finder) =>
      find.descendant(of: find.byType(SideMenu), matching: finder);

  group('connection indicator', () {
    testWidgets('appears when the channel drops and leaves when it is back', (
      tester,
    ) async {
      pending = 0;
      await pumpShell(tester);
      expect(find.text('Reconectando…'), findsNothing);
      expect(find.text('Sin conexión'), findsNothing);

      realtime.setStatus(ConnectionStatus.reconnecting);
      await tester.pumpAndSettle();
      expect(find.text('Reconectando…'), findsOneWidget);

      realtime.setStatus(ConnectionStatus.offline);
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión'), findsOneWidget);
      expect(find.text('Reconectando…'), findsNothing);

      realtime.setStatus(ConnectionStatus.connected);
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión'), findsNothing);
      expect(find.text('Reconectando…'), findsNothing);
    });
  });

  group('pending alerts counter', () {
    testWidgets('shows the pending alerts next to «Alertas IA»', (
      tester,
    ) async {
      pending = 6;
      await pumpShell(tester);

      expect(inMenu(find.text('6')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('^Alertas IA, 6 alertas pendientes')),
        findsOneWidget,
      );
    });

    testWidgets('follows the ai_alerts signals of Realtime', (tester) async {
      pending = 6;
      await pumpShell(tester);

      // Another analyst resolves one.
      pending = 5;
      realtime.simulateAlertChange('a1');
      await tester.pumpAndSettle();
      expect(inMenu(find.text('5')), findsOneWidget);
      expect(inMenu(find.text('6')), findsNothing);

      // The simulated AI raises a new one.
      pending = 6;
      realtime.simulateAlertChange('a2');
      await tester.pumpAndSettle();
      expect(inMenu(find.text('6')), findsOneWidget);
    });

    testWidgets('hides when nothing is pending', (tester) async {
      pending = 1;
      await pumpShell(tester);
      expect(inMenu(find.text('1')), findsOneWidget);

      pending = 0;
      realtime.simulateAlertChange('a1');
      await tester.pumpAndSettle();
      expect(inMenu(find.text('0')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('^Alertas IA, ')), findsNothing);
    });

    testWidgets('caps a large count at 99+', (tester) async {
      pending = 317;
      await pumpShell(tester);

      expect(inMenu(find.text('99+')), findsOneWidget);
    });
  });
}
