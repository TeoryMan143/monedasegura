import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:monedasegura/core/domain/alert_status.dart';
import 'package:monedasegura/core/domain/fraud_type.dart';
import 'package:monedasegura/core/domain/page_result.dart';
import 'package:monedasegura/core/errors/failure.dart';
import 'package:monedasegura/core/realtime/fake_realtime_service.dart';
import 'package:monedasegura/core/realtime/realtime_service.dart';
import 'package:monedasegura/features/alerts/data/alerts_repository.dart';
import 'package:monedasegura/features/alerts/domain/ai_alert.dart';
import 'package:monedasegura/features/alerts/domain/alert_detail.dart';
import 'package:monedasegura/features/alerts/domain/alerts_query.dart';
import 'package:monedasegura/features/alerts/domain/resolve_alert_input.dart';
import 'package:monedasegura/features/alerts/presentation/controllers/alerts_providers.dart';
import 'package:monedasegura/features/auth/domain/analyst.dart';
import 'package:monedasegura/features/auth/presentation/controllers/session_controller.dart';
import 'package:monedasegura/features/customer/domain/customer_view.dart';
import 'package:monedasegura/features/customer/presentation/controllers/customer_view_controller.dart';

import '../../../helpers/fake_realtime.dart';

class _MockRepository extends Mock implements AlertsRepository {}

class _SignedInSession extends SessionController {
  @override
  Analyst? build() => const Analyst(
    id: 'an1',
    email: 'laura@banco.co',
    fullName: 'Laura Gómez',
  );
}

class _SignedOutSession extends SessionController {
  @override
  Analyst? build() => null;
}

final _alert = AiAlert(
  id: 'a1',
  code: 'AL-1042',
  customerId: 'c1',
  customerName: 'Juan Pérez',
  score: 92,
  suggestedType: FraudType.accountTakeover,
  summary: 'Resumen',
  status: AlertStatus.pending,
  generatedAt: DateTime.utc(2026, 11, 5),
);

const _input = ResolveAlertInput(
  alertId: 'a1',
  action: ResolveAlertAction.reject,
);

void main() {
  late _MockRepository repository;
  late FakeRealtimeService realtime;

  setUpAll(() {
    registerFallbackValue(const AlertsQuery());
    registerFallbackValue(_input);
  });

  setUp(() {
    repository = _MockRepository();
    when(() => repository.list(any()))
        .thenAnswer((_) async => PageResult(items: [_alert], total: 1));
    when(() => repository.resolve(any())).thenAnswer((_) async {});
  });

  ProviderContainer containerFor({
    bool signedIn = true,
    void Function()? onCustomerLoad,
  }) {
    final container = ProviderContainer(
      overrides: [
        alertsRepositoryProvider.overrideWithValue(repository),
        realtimeServiceProvider.overrideWithValue(realtime = fakeRealtime()),
        sessionProvider.overrideWith(
          signedIn ? _SignedInSession.new : _SignedOutSession.new,
        ),
        customerViewProvider('c1').overrideWith((ref) async {
          onCustomerLoad?.call();
          return const CustomerView(
            id: 'c1',
            fullName: 'Juan Pérez',
            accounts: [],
            pendingAlerts: 1,
          );
        }),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('alertsPageProvider asks the repository for the query', () async {
    const query = AlertsQuery(minScore: 80, page: 2);

    final page = await containerFor().read(alertsPageProvider(query).future);

    expect(page.total, 1);
    expect(page.items.single.code, 'AL-1042');
    verify(() => repository.list(query)).called(1);
  });

  test('alertDetailProvider asks the repository for the alert', () async {
    final detail = AlertDetail(
      alert: _alert,
      modelVersion: 'v2.1',
      reasons: const [],
      transactions: const [],
    );
    when(() => repository.getById('a1')).thenAnswer((_) async => detail);

    final result = await containerFor().read(alertDetailProvider('a1').future);

    expect(result.modelVersion, 'v2.1');
  });

  test('an open alert reloads only when Realtime names it', () async {
    final detail = AlertDetail(
      alert: _alert,
      modelVersion: 'v2.1',
      reasons: const [],
      transactions: const [],
    );
    when(() => repository.getById('a1')).thenAnswer((_) async => detail);
    final container = containerFor();
    container.listen(alertDetailProvider('a1'), (_, _) {});
    await container.read(alertDetailProvider('a1').future);

    realtime.simulateAlertChange('a2');
    await Future<void>.delayed(Duration.zero);
    await container.read(alertDetailProvider('a1').future);
    verify(() => repository.getById('a1')).called(1);

    realtime.simulateAlertChange('a1');
    await Future<void>.delayed(Duration.zero);
    await container.read(alertDetailProvider('a1').future);
    verify(() => repository.getById('a1')).called(1);
  });

  test('resolving sends the input and reloads the inbox', () async {
    final container = containerFor();
    container.listen(alertsPageProvider(const AlertsQuery()), (_, _) {});
    await container.read(alertsPageProvider(const AlertsQuery()).future);

    await container.read(resolveAlertProvider)(_input);
    await container.read(alertsPageProvider(const AlertsQuery()).future);

    verify(() => repository.resolve(_input)).called(1);
    verify(() => repository.list(any())).called(2);
  });

  test('resolving reloads the pending alerts of the customer view', () async {
    var loads = 0;
    final container = containerFor(onCustomerLoad: () => loads++);
    container.listen(customerViewProvider('c1'), (_, _) {});
    await container.read(customerViewProvider('c1').future);

    await container.read(resolveAlertProvider)(_input);
    await container.read(customerViewProvider('c1').future);

    expect(loads, 2);
  });

  test('resolving without a session fails and writes nothing', () async {
    final container = containerFor(signedIn: false);

    await expectLater(
      container.read(resolveAlertProvider)(_input),
      throwsA(isA<UnauthorizedFailure>()),
    );
    verifyNever(() => repository.resolve(any()));
  });

  test('a conflict reaches the screen and the inbox is not reloaded', () async {
    when(() => repository.resolve(any()))
        .thenThrow(const Failure.conflict(key: 'alert_already_resolved'));
    final container = containerFor();
    container.listen(alertsPageProvider(const AlertsQuery()), (_, _) {});
    await container.read(alertsPageProvider(const AlertsQuery()).future);

    await expectLater(
      container.read(resolveAlertProvider)(_input),
      throwsA(isA<ConflictFailure>()),
    );

    verify(() => repository.list(any())).called(1);
  });
}
