import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/catalogs/catalog_providers.dart';
import '../../../core/config/env.dart';
import '../../../core/domain/catalog_models.dart';
import '../../../core/errors/failure_mapper.dart';
import '../../../core/local_writes/local_writes_provider.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/audit_entry.dart';
import '../domain/label_history.dart';
import 'fake_audit_repository.dart';

/// Reads the history of a transaction for N-03 (HU-15): the `audit_log` of its label and
/// of its alerts. The triggers write every change there, so nothing else is added.
class AuditRepository {
  AuditRepository(this._client, {required this.fraudTypes});

  final SupabaseClient _client;

  /// The `fraud_types` catalog, to turn the `final_type_id` of an alert into its code.
  final Future<List<CatalogFraudType>> Function() fraudTypes;

  static const _columns =
      'id, action, analyst_id, old_value, new_value, created_at, '
      'analyst:analysts(full_name)';

  /// Every change of [transactionId], newest first, and its AI alerts.
  ///
  /// The label rows carry the `transaction_id`; the alert rows do not, they are found by
  /// `entity_id`. So no row is read twice.
  Future<LabelHistory> fetchLabelHistory(int transactionId) async {
    try {
      final links = await _client
          .from('ai_alert_transactions')
          .select('alert_id, ai_alerts(code, score, generated_at)')
          .eq('transaction_id', transactionId);
      final alerts = {
        for (final link in links)
          link['alert_id'] as String: historyAlertFromRow(
            link['ai_alerts'] as Map<String, dynamic>,
          ),
      };
      final results = await Future.wait<List<Map<String, dynamic>>>([
        _client
            .from('audit_log')
            .select(_columns)
            .eq('transaction_id', transactionId),
        if (alerts.isNotEmpty)
          _client
              .from('audit_log')
              .select(_columns)
              .eq('entity', 'ai_alerts')
              .inFilter('entity_id', alerts.keys.toList()),
      ]);
      final catalog = results.length > 1
          ? await fraudTypes()
          : const <CatalogFraudType>[];
      final codes = {for (final type in catalog) type.id: type.code};
      return LabelHistory(
        entries: newestFirst([
          for (final rows in results)
            for (final row in rows)
              AuditEntry.fromJson(withFinalTypeCode(row, codes)),
        ]),
        alerts: alerts.values.toList()
          ..sort((a, b) => a.generatedAt.compareTo(b.generatedAt)),
      );
    } catch (error) {
      throw mapToFailure(error);
    }
  }
}

/// An embedded `ai_alerts` row with its code, score and date.
HistoryAlert historyAlertFromRow(Map<String, dynamic> row) => HistoryAlert(
  code: row['code'] as String,
  score: row['score'] as int,
  generatedAt: DateTime.parse(row['generated_at'] as String),
);

/// An alert row keeps its `final_type_id`; `auditChanges` reads the type by its code.
Map<String, dynamic> withFinalTypeCode(
  Map<String, dynamic> row,
  Map<int, String> codes,
) {
  Map<String, dynamic>? convert(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    if (!value.containsKey('final_type_id')) return value;
    return {...value, 'final_type': codes[value['final_type_id']]};
  }

  return {
    ...row,
    'old_value': convert(row['old_value']),
    'new_value': convert(row['new_value']),
  };
}

/// The audit repository of the app. With `--dart-define=USE_FAKE_DATA=true` (no
/// backend) it is [FakeAuditRepository].
final auditRepositoryProvider = Provider<AuditRepository>(
  (ref) => Env.useFakeData
      ? FakeAuditRepository(ref.watch(localWritesStoreProvider))
      : AuditRepository(
          ref.watch(supabaseClientProvider),
          fraudTypes: () => ref.read(fraudTypesProvider.future),
        ),
  name: 'auditRepositoryProvider',
);
