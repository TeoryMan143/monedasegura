import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:monedasegura/core/catalogs/catalog_providers.dart';
import 'package:monedasegura/core/domain/alert_status.dart';
import 'package:monedasegura/core/domain/catalog_models.dart';
import 'package:monedasegura/core/domain/confidence_level.dart';
import 'package:monedasegura/core/domain/fraud_type.dart';
import 'package:monedasegura/core/domain/severity.dart';
import 'package:monedasegura/core/domain/verdict.dart';
import 'package:monedasegura/core/local_writes/local_writes_store.dart';
import 'package:monedasegura/features/alerts/domain/ai_alert.dart';
import 'package:monedasegura/features/alerts/domain/alert_detail.dart';
import 'package:monedasegura/features/alerts/domain/alert_transaction.dart';
import 'package:monedasegura/features/alerts/presentation/controllers/alerts_providers.dart';
import 'package:monedasegura/features/alerts/presentation/controllers/resolve_alert_controller.dart';
import 'package:monedasegura/features/auth/domain/analyst.dart';
import 'package:monedasegura/features/auth/presentation/controllers/session_controller.dart';
import 'package:monedasegura/features/labeling/data/fake_labeling_repository.dart';
import 'package:monedasegura/features/labeling/data/label_writer.dart';
import 'package:monedasegura/features/labeling/data/labeling_repository.dart';
import 'package:monedasegura/features/labeling/domain/label_form.dart';
import 'package:monedasegura/features/labeling/domain/transaction_selection.dart';
import 'package:monedasegura/features/labeling/presentation/controllers/bulk_label_controller.dart';
import 'package:monedasegura/features/labeling/presentation/controllers/classification_controller.dart';
import 'package:monedasegura/features/labeling/presentation/controllers/transaction_selection_controller.dart';
import 'package:monedasegura/features/statistics/data/statistics_repository.dart';
import 'package:monedasegura/features/statistics/domain/ai_performance.dart';
import 'package:monedasegura/features/statistics/domain/confusion_matrix.dart';
import 'package:monedasegura/features/statistics/domain/fraud_kpis.dart';
import 'package:monedasegura/features/statistics/domain/statistics_filter.dart';
import 'package:monedasegura/features/statistics/domain/stats_group_by.dart';
import 'package:monedasegura/features/statistics/presentation/controllers/statistics_providers.dart';

/// The statistics ask the database again after the analyst saves (HU-13).

class _MockRepository extends Mock implements StatisticsRepository {}

class _SignedIn extends SessionController {
  @override
  Analyst? build() => const Analyst(
    id: 'a1',
    email: 'laura.gomez@monedasegura.test',
    fullName: 'Laura Gómez',
  );
}

const _all = StatisticsFilter();
const _colombia = StatisticsFilter(countryCode: 'CO');

/// A transaction of the fake repository without a label.
const _unlabeled = 48301;

/// One it has, whose save fails.
const _failing = 48219;

const _fraud = LabelForm(
  verdict: Verdict.fraud,
  fraudTypes: [FraudType.phishing],
  confidence: ConfidenceLevel.high,
  severity: Severity.high,
);

final _alert = AlertDetail(
  alert: AiAlert(
    id: 'al1',
    code: 'AL-1042',
    customerId: 'c1',
    customerName: 'Juan Pérez',
    score: 92,
    suggestedType: FraudType.accountTakeover,
    summary: 'Resumen',
    status: AlertStatus.pending,
    generatedAt: DateTime.utc(2026, 11, 5),
  ),
  modelVersion: 'v2.1',
  reasons: const [],
  transactions: const [
    AlertTransaction(
      transactionId: 10,
      code: 'TX-10',
      isPrimary: true,
      amount: 1000,
      currencyCode: 'COP',
    ),
  ],
);

void main() {
  late _MockRepository repository;
  late ProviderContainer container;

  setUpAll(() {
    registerFallbackValue(const StatisticsFilter());
    registerFallbackValue(StatsGroupBy.type);
  });

  setUp(() {
    repository = _MockRepository();
    when(() => repository.fraudKpis(any())).thenAnswer(
      (_) async => const FraudKpis(
        labeledCount: 1,
        totalCount: 4,
        fraudCount: 1,
        committedAmountCop: 100,
      ),
    );
    when(() => repository.fraudOverTime(any())).thenAnswer((_) async => []);
    when(() => repository.fraudGrouped(any(), any()))
        .thenAnswer((_) async => []);
    when(() => repository.aiPerformance(any())).thenAnswer(
      (_) async =>
          const AiPerformance(confirmed: 1, rejected: 0, reclassified: 0),
    );
    when(() => repository.confusionMatrix(any())).thenAnswer(
      (_) async => const ConfusionMatrix(rows: [], columns: [], cells: []),
    );
    container = ProviderContainer(
      overrides: [
        statisticsRepositoryProvider.overrideWithValue(repository),
        labelingRepositoryProvider.overrideWithValue(
          FakeLabelingRepository(
            LocalLabelWriter(
              LocalWritesStore(
                delay: Duration.zero,
                failingTransactionIds: const {_failing},
              ),
            ),
          ),
        ),
        sessionProvider.overrideWith(_SignedIn.new),
        fraudTypesProvider.overrideWith(
          (ref) async => const <CatalogFraudType>[],
        ),
        alertDetailProvider('al1').overrideWith((ref) async => _alert),
        resolveAlertProvider.overrideWithValue((input) async {}),
      ],
    );
    addTearDown(container.dispose);
  });

  const grouped = (filter: _all, by: StatsGroupBy.type);

  /// Waits for every statistic, which asks the repository if it was invalidated.
  Future<void> readStatistics() => Future.wait<Object>([
    container.read(fraudKpisProvider(_all).future),
    container.read(fraudKpisProvider(_colombia).future),
    container.read(fraudOverTimeProvider(_all).future),
    container.read(fraudGroupedProvider(grouped).future),
    container.read(aiStatsProvider(_all).future),
    container.read(confusionMatrixProvider(_all).future),
  ]);

  /// Loads the statistics and keeps them alive, as the page behind another destination
  /// of the side menu.
  Future<void> openStatistics() async {
    container
      ..listen(fraudKpisProvider(_all), (_, _) {})
      ..listen(fraudKpisProvider(_colombia), (_, _) {})
      ..listen(fraudOverTimeProvider(_all), (_, _) {})
      ..listen(fraudGroupedProvider(grouped), (_, _) {})
      ..listen(aiStatsProvider(_all), (_, _) {})
      ..listen(confusionMatrixProvider(_all), (_, _) {});
    await readStatistics();
  }

  void expectLoads(int times) {
    verify(() => repository.fraudKpis(_all)).called(times);
    verify(() => repository.fraudKpis(_colombia)).called(times);
    verify(() => repository.fraudOverTime(_all)).called(times);
    verify(() => repository.fraudGrouped(_all, StatsGroupBy.type))
        .called(times);
    verify(() => repository.aiPerformance(_all)).called(times);
    verify(() => repository.confusionMatrix(_all)).called(times);
  }

  Future<bool> saveOne(int transactionId) async {
    final provider = classificationProvider(transactionId);
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    final controller = container.read(provider.notifier)
      ..change(_fraud, LabelField.verdict);
    return controller.save();
  }

  test('saving one label reloads every statistic', () async {
    await openStatistics();

    expect(await saveOne(_unlabeled), isTrue);
    await readStatistics();

    expectLoads(2);
  });

  test('saving many labels reloads every statistic', () async {
    await openStatistics();
    const scope = SelectionScope.transactions;
    final selection = selectedTransactionsProvider(scope);
    final bulk = bulkLabelProvider(scope);
    container
      ..listen(selection, (_, _) {})
      ..listen(bulk, (_, _) {});
    container.read(selection.notifier).selectAll(const [
      SelectedTransaction(id: 1, isLabeled: false),
      SelectedTransaction(id: 2, isLabeled: false),
    ]);
    container.read(bulk.notifier).change(_fraud, LabelField.verdict);

    expect(
      await container.read(bulk.notifier).apply(container.read(selection)),
      isTrue,
    );
    await readStatistics();

    expectLoads(2);
  });

  test('resolving an alert reloads every statistic', () async {
    await openStatistics();
    final provider = resolveAlertControllerProvider('al1');
    container.listen(provider, (_, _) {});
    container
        .read(provider.notifier)
        .change(
          const LabelForm(
            confidence: ConfidenceLevel.high,
            severity: Severity.medium,
          ),
          LabelField.severity,
        );

    expect(await container.read(provider.notifier).submit(), isTrue);
    await readStatistics();

    expectLoads(2);
  });

  test('a failed save keeps the statistics as they were', () async {
    await openStatistics();

    expect(await saveOne(_failing), isFalse);
    await readStatistics();

    expectLoads(1);
  });
}
