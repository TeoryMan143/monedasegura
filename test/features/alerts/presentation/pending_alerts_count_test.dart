import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:monedasegura/core/catalogs/catalog_providers.dart';
import 'package:monedasegura/core/domain/catalog_models.dart';
import 'package:monedasegura/core/errors/failure.dart';
import 'package:monedasegura/core/realtime/fake_realtime_service.dart';
import 'package:monedasegura/core/realtime/realtime_service.dart';
import 'package:monedasegura/features/alerts/data/alerts_repository.dart';
import 'package:monedasegura/features/alerts/domain/resolve_alert_input.dart';
import 'package:monedasegura/features/alerts/presentation/controllers/alerts_providers.dart';
import 'package:monedasegura/features/auth/domain/analyst.dart';
import 'package:monedasegura/features/auth/presentation/controllers/session_controller.dart';

import '../../../helpers/fake_realtime.dart';

class _MockRepository extends Mock implements AlertsRepository {}

class _SignedIn extends SessionController {
  @override
  Analyst? build() => const Analyst(
    id: 'an1',
    email: 'laura@banco.co',
    fullName: 'Laura Gómez',
  );
}

/// The counter next to «Alertas IA» in the side menu (HU-06, HU-16).
void main() {
  setUpAll(() {
    registerFallbackValue(
      const ResolveAlertInput(alertId: 'a1', action: ResolveAlertAction.reject),
    );
  });

  late _MockRepository repository;
  late ProviderContainer container;
  late List<int> pending;
  late FakeRealtimeService realtime;

  setUp(() {
    repository = _MockRepository();
    // Each call returns the next value: the count before and after a change.
    pending = [6, 5];
    when(() => repository.countPending())
        .thenAnswer((_) async => pending.removeAt(0));
    when(
      () => repository.resolve(
        any(),
        fraudTypes: any(named: 'fraudTypes'),
        analystId: any(named: 'analystId'),
        analystName: any(named: 'analystName'),
      ),
    ).thenAnswer((_) async {});
  });

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [
        alertsRepositoryProvider.overrideWithValue(repository),
        realtimeServiceProvider.overrideWithValue(realtime = fakeRealtime()),
        sessionProvider.overrideWith(_SignedIn.new),
        fraudTypesProvider.overrideWith(
          (ref) async => const <CatalogFraudType>[],
        ),
      ],
    );
    addTearDown(container.dispose);
    // autoDispose: the listener keeps it alive, as the side menu does.
    container.listen(pendingAlertsCountProvider, (_, _) {});
    return container;
  }

  test('reads the pending alerts from the repository', () async {
    container = createContainer();

    expect(await container.read(pendingAlertsCountProvider.future), 6);
    verify(() => repository.countPending()).called(1);
  });

  test('reloads when Realtime reports alert changes', () async {
    container = createContainer();
    await container.read(pendingAlertsCountProvider.future);

    // Another analyst resolved one: the database announces it.
    realtime.simulateAlertChange('a1');
    await Future<void>.delayed(Duration.zero);

    expect(await container.read(pendingAlertsCountProvider.future), 5);
  });

  test(
    'resolving an alert here drops it without waiting for Realtime',
    () async {
      container = createContainer();
      await container.read(pendingAlertsCountProvider.future);

      await container.read(resolveAlertProvider)(
        const ResolveAlertInput(
          alertId: 'a1',
          action: ResolveAlertAction.reject,
        ),
      );

      expect(await container.read(pendingAlertsCountProvider.future), 5);
    },
  );

  test('a failed count is an error, so the menu hides the badge', () async {
    when(() => repository.countPending()).thenThrow(const Failure.network());
    container = createContainer();

    await Future<void>.delayed(Duration.zero);

    // In error (the menu hides the badge); Riverpod retries it by itself.
    final state = container.read(pendingAlertsCountProvider);
    expect(state.hasError, isTrue);
    expect(state.error, isA<NetworkFailure>());
  });
}
