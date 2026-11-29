import 'package:freezed_annotation/freezed_annotation.dart';

import '../domain/audit_action.dart';
import '../domain/confidence_level.dart';
import '../domain/fraud_type.dart';
import '../domain/severity.dart';
import '../domain/verdict.dart';

part 'fake_labels_models.freezed.dart';

/// What the analyst chose for a transaction, in one form or in a bulk one.
@freezed
abstract class LabelValues with _$LabelValues {
  const factory LabelValues({
    required Verdict verdict,
    required ConfidenceLevel confidence,
    Severity? severity,
    String? justification,
    @Default(<FraudType>[]) List<FraudType> fraudTypes,
  }) = _LabelValues;
}

/// A row of the fake `labels` table: the current label of a transaction.
@freezed
abstract class FakeLabel with _$FakeLabel {
  const factory FakeLabel({
    required int transactionId,
    required LabelValues values,

    /// The last analyst who saved it.
    required String analystId,
    required String analystName,
    required DateTime createdAt,
    required DateTime updatedAt,

    /// 1 when created, plus one per edit.
    required int version,
  }) = _FakeLabel;
}

/// A row of the fake `audit_log`. [oldValue] and [newValue] use database values.
@freezed
abstract class FakeAuditEntry with _$FakeAuditEntry {
  const factory FakeAuditEntry({
    required AuditAction action,
    required String analystId,
    required String analystName,
    required DateTime createdAt,
    required int transactionId,

    /// Null when the label is created.
    Map<String, Object?>? oldValue,
    required Map<String, Object?> newValue,
  }) = _FakeAuditEntry;
}
