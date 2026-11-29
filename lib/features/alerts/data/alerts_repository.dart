import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/alert_status.dart';
import '../../../core/domain/page_result.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_mapper.dart';
import '../../../core/local_writes/local_writes_store.dart';
import '../domain/ai_alert.dart';
import '../domain/alert_detail.dart';
import '../domain/alerts_query.dart';
import '../domain/resolve_alert_input.dart';

/// Reads the alerts of the inbox and the detail from `ai_alerts` (HU-06, HU-07).
///
/// There is no alerts view, so the related rows come embedded by PostgREST. Filters, order
/// and pagination run in the database, and resolving goes through the `resolve_alert` RPC.
/// Reads still merge what the [LocalWritesStore] holds over what the database says.
class AlertsRepository {
  AlertsRepository(this._client, this._localWrites);

  final SupabaseClient _client;
  final LocalWritesStore _localWrites;

  static const _table = 'ai_alerts';

  // Without `suggested_type` and the embedded tables of the detail: see [_detailColumns].
  static const _listColumns =
      'id, code, customer_id, score, summary, status, generated_at, resolved_by, '
      'resolved_at, customers(first_names, last_names), '
      'final_type:fraud_types!final_type_id(code), '
      'resolver:analysts!resolved_by(full_name)';

  static const _detailColumns =
      '$_listColumns, account_id, model_version, '
      'suggested_type:fraud_types!suggested_type_id(code), '
      'ai_alert_reasons(id, position, weight, title, evidence, metric), '
      'ai_alert_transactions(is_primary, '
      'transactions(id, code, amount, currency_code, is_labeled))';

  /// PostgREST error code when a page starts past the last row.
  static const _rangeNotSatisfiable = 'PGRST103';

  /// One page of the inbox, highest score first. A page past the end, because its alerts
  /// were resolved meanwhile, comes back empty with the current total.
  Future<PageResult<AiAlert>> list(AlertsQuery query) async {
    try {
      // Filtering by the suggested type needs the embedded row to be required (`!inner`).
      final suggested = query.suggestedType == null
          ? 'suggested_type:fraud_types!suggested_type_id(code)'
          : 'suggested_type:fraud_types!suggested_type_id!inner(code)';
      var request = _client.from(_table).select('$_listColumns, $suggested');

      request = _filterByStatus(request, query.status);
      final minScore = query.minScore;
      if (minScore != null) request = request.gte('score', minScore);
      final type = query.suggestedType;
      if (type != null) request = request.eq('suggested_type.code', type.code);

      final response = await request
          .order('score', ascending: false)
          // Rows with the same score keep their order from one page to the next.
          .order('generated_at', ascending: false)
          .order('id', ascending: false)
          .range(query.from, query.to)
          .count(CountOption.exact);
      return PageResult(
        items: [
          for (final row in response.data) _withSession(AiAlert.fromJson(row)),
        ],
        total: response.count,
      );
    } on PostgrestException catch (error) {
      if (error.code != _rangeNotSatisfiable || query.page == 1) {
        throw mapToFailure(error);
      }
      // The error does not carry the total in a stable field: the first page does.
      final first = await list(query.copyWith(page: 1));
      return PageResult(items: const [], total: first.total);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  /// Pending alerts in the shared inbox, for the counter next to «Alertas IA» in the side
  /// menu (HU-06, HU-16). Counts in the database without reading rows, and leaves out
  /// the alerts this session resolved, as [list] does.
  Future<int> countPending() async {
    try {
      return await _filterByStatus(
        _client.from(_table).count(CountOption.exact),
        AlertStatus.pending,
      );
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  /// The alert with its reasons and the transactions involved.
  ///
  /// Throws [Failure.notFound] when there is no alert with that [id].
  Future<AlertDetail> getById(String id) async {
    try {
      final row = await _client
          .from(_table)
          .select(_detailColumns)
          .eq('id', id)
          .maybeSingle();
      if (row == null) throw const Failure.notFound();
      final detail = AlertDetail.fromRow(row);
      return detail.copyWith(
        alert: _withSession(detail.alert),
        transactions: [
          for (final transaction in detail.transactions)
            // A label saved in this session is not in the database yet.
            transaction.copyWith(
              isLabeled:
                  transaction.isLabeled ||
                  _localWrites.labelFor(transaction.transactionId) != null,
            ),
        ],
      );
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  /// Resolves an alert (HU-08) with the `resolve_alert` RPC, which locks the alert, so
  /// the first analyst wins, changes its status and labels the transactions that were not
  /// excluded. The database takes the analyst from the session.
  ///
  /// Fails with:
  /// - [Failure.conflict] `alert_already_resolved`, if someone resolved it first.
  /// - [Failure.notFound], if there is no such alert.
  /// - [Failure.validation] with the key of the rule the input breaks.
  Future<void> resolve(ResolveAlertInput input) async {
    try {
      await _client.rpc<dynamic>(
        'resolve_alert',
        params: {
          'p_alert_id': input.alertId,
          'p_action': input.action.status.dbValue,
          'p_confidence': input.confidence?.dbValue,
          'p_final_type_id': input.finalTypeId,
          'p_severity': input.severity?.dbValue,
          'p_justification': input.justification,
          'p_excluded_transaction_ids': input.excludedTransactionIds,
        },
      );
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  /// The alerts resolved in this session are still pending in the database.
  ///
  /// - Pending: they are left out, by ID, so the total stays exact.
  /// - Resolved: the ones this session resolved to that status join the ones the database
  ///   already has in it.
  PostgrestFilterBuilder<T> _filterByStatus<T>(
    PostgrestFilterBuilder<T> request,
    AlertStatus status,
  ) {
    final session = _localWrites.alertResolutions;
    if (status == AlertStatus.pending) {
      if (session.isEmpty) return request.eq('status', status.dbValue);
      return request
          .eq('status', status.dbValue)
          .not('id', 'in', '(${session.keys.join(',')})');
    }
    final ids = [
      for (final MapEntry(:key, :value) in session.entries)
        if (value.status == status) key,
    ];
    if (ids.isEmpty) return request.eq('status', status.dbValue);
    return request.or('status.eq.${status.dbValue},id.in.(${ids.join(',')})');
  }

  /// [alert] with the resolution of this session, if the analyst resolved it.
  AiAlert _withSession(AiAlert alert) {
    final resolution = _localWrites.alertResolutionFor(alert.id);
    if (resolution == null) return alert;
    return alert.copyWith(
      status: resolution.status,
      resolvedBy: resolution.analystId,
      resolvedByName: resolution.analystName,
      resolvedAt: resolution.resolvedAt,
      finalType: resolution.finalType,
    );
  }
}
