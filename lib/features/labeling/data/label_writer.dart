import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/catalogs/catalog_providers.dart';
import '../../../core/config/env.dart';
import '../../../core/domain/catalog_models.dart';
import '../../../core/domain/confidence_level.dart';
import '../../../core/domain/fraud_type.dart';
import '../../../core/domain/severity.dart';
import '../../../core/domain/verdict.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_mapper.dart';
import '../../../core/fake_backend/fake_labels.dart';
import '../../../core/fake_backend/fake_labels_models.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/classification_target.dart';
import '../domain/label_form.dart';
import 'labeling_repository.dart';

/// Where a label is saved (HU-04). The panel and [LabelingRepository] only see this
/// interface: [labelWriterProvider] decides where labels go.
abstract interface class LabelWriter {
  /// Saves [form], which must already pass `validateLabel`, as the given analyst.
  Future<SavedLabel> save({
    required int transactionId,
    required LabelForm form,
    required String analystId,
    required String analystName,
  });

  /// Saves the same [form], which must already pass `validateLabel`, on every
  /// transaction (HU-05). All of them are saved or none. Returns how many already had
  /// a label.
  Future<int> saveMany({
    required Set<int> transactionIds,
    required LabelForm form,
    required String analystId,
    required String analystName,
  });
}

/// Without a backend (`USE_FAKE_DATA` and tests): labels go to [FakeLabels], which also
/// keeps their audit entries, and stay while the app is open.
class FakeLabelWriter implements LabelWriter {
  FakeLabelWriter(this._labels);

  final FakeLabels _labels;

  @override
  Future<SavedLabel> save({
    required int transactionId,
    required LabelForm form,
    required String analystId,
    required String analystName,
  }) async {
    final saved = await _labels.saveLabel(
      transactionId: transactionId,
      values: _values(form),
      analystId: analystId,
      analystName: analystName,
    );
    return savedLabelFromFake(saved);
  }

  @override
  Future<int> saveMany({
    required Set<int> transactionIds,
    required LabelForm form,
    required String analystId,
    required String analystName,
  }) => _labels.saveLabels(
    transactionIds: transactionIds,
    values: _values(form),
    analystId: analystId,
    analystName: analystName,
  );

  LabelValues _values(LabelForm form) {
    final (:verdict, :confidence) = _required(form);
    return LabelValues(
      verdict: verdict,
      confidence: confidence,
      severity: _severity(form),
      justification: _justification(form),
      fraudTypes: _fraudTypes(form),
    );
  }

  /// The label of [transactionId], or null if it has none.
  SavedLabel? labelFor(int transactionId) =>
      switch (_labels.labelFor(transactionId)) {
        final label? => savedLabelFromFake(label),
        null => null,
      };
}

/// Saves in Supabase through the `label_transactions` RPC, which writes `labels`,
/// `label_fraud_types` and, by trigger, `audit_log` and `is_labeled`. Then it reads the
/// label back for the analyst's name and the date.
///
/// Every error comes from the database: the failing demo case (E-03) is only simulated
/// by [FakeLabelWriter].
class SupabaseLabelWriter implements LabelWriter {
  SupabaseLabelWriter(this._client, {required this.fraudTypes});

  final SupabaseClient _client;

  /// The `fraud_types` catalog, which turns each type into the id the RPC takes.
  final Future<List<CatalogFraudType>> Function() fraudTypes;

  @override
  Future<SavedLabel> save({
    required int transactionId,
    required LabelForm form,
    required String analystId,
    required String analystName,
  }) async {
    try {
      await _labelTransactions({transactionId}, form);
      final row = await _client
          .from('labels')
          .select(LabelingRepository.labelColumns)
          .eq('transaction_id', transactionId)
          .single();
      return savedLabelFromRow(row);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<int> saveMany({
    required Set<int> transactionIds,
    required LabelForm form,
    required String analystId,
    required String analystName,
  }) async {
    try {
      return await _labelTransactions(transactionIds, form);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  /// Calls `label_transactions`, which returns how many already had a label.
  Future<int> _labelTransactions(
    Set<int> transactionIds,
    LabelForm form,
  ) async {
    final (:verdict, :confidence) = _required(form);
    final catalog = await fraudTypes();
    final ids = {for (final type in catalog) type.code: type.id};
    return _client.rpc<int>(
      'label_transactions',
      params: {
        'p_transaction_ids': transactionIds.toList(),
        'p_verdict': verdict.dbValue,
        'p_confidence': confidence.dbValue,
        'p_fraud_type_ids': [
          for (final type in _fraudTypes(form))
            ids[type.dbValue] ??
                (throw Failure.unknown(
                  message: 'Fraud type not in the catalog: ${type.dbValue}',
                )),
        ],
        'p_severity': _severity(form)?.dbValue,
        'p_justification': _justification(form),
      },
    );
  }
}

/// Where the app saves labels: in Supabase ([SupabaseLabelWriter]), so they are still
/// there after a restart. In memory ([FakeLabelWriter]) without a backend
/// (`USE_FAKE_DATA`).
final labelWriterProvider = Provider<LabelWriter>(
  (ref) => Env.useFakeData
      ? FakeLabelWriter(ref.watch(fakeLabelsProvider))
      : SupabaseLabelWriter(
          ref.watch(supabaseClientProvider),
          fraudTypes: () => ref.read(fraudTypesProvider.future),
        ),
  name: 'labelWriterProvider',
);

({Verdict verdict, ConfidenceLevel confidence}) _required(LabelForm form) {
  final verdict = form.verdict;
  final confidence = form.confidence;
  if (verdict == null || confidence == null) {
    throw const Failure.validation(key: 'label_incomplete');
  }
  return (verdict: verdict, confidence: confidence);
}

/// No fraude never carries a severity or fraud types, even if the form still has them.
Severity? _severity(LabelForm form) =>
    form.verdict == Verdict.notFraud ? null : form.severity;

List<FraudType> _fraudTypes(LabelForm form) =>
    form.verdict == Verdict.notFraud ? const [] : form.fraudTypes;

String? _justification(LabelForm form) {
  final text = form.justification.trim();
  return text.isEmpty ? null : text;
}

/// A row of [FakeLabels] as the panel shows it.
SavedLabel savedLabelFromFake(FakeLabel label) => SavedLabel(
  verdict: label.values.verdict,
  confidence: label.values.confidence,
  severity: label.values.severity,
  justification: label.values.justification,
  fraudTypes: label.values.fraudTypes,
  analystName: label.analystName,
  updatedAt: label.updatedAt,
);
