import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/demo_cases.dart';
import '../domain/audit_action.dart';
import '../errors/failure.dart';
import 'fake_labels_models.dart';

/// Transactions that fail to save on purpose, to show E-03 (HU-04).
const Set<int> demoFailingTransactionIds = {DemoCases.failingTransactionId};

/// The `labels` table and its `audit_log` rows without a backend (`USE_FAKE_DATA` and
/// tests). The fake repositories read it as the real ones read the database, and
/// `FakeLabelWriter` writes it as `label_transactions` does.
///
/// Each write waits [delay] so the UI shows «Guardando…», and it applies completely or
/// not at all.
class FakeLabels {
  FakeLabels({
    this.failingTransactionIds = demoFailingTransactionIds,
    this.delay = const Duration(milliseconds: 400),
    this._clock = DateTime.now,
  });

  final Set<int> failingTransactionIds;
  final Duration delay;
  final DateTime Function() _clock;

  final Map<int, FakeLabel> _labels = {};
  final List<FakeAuditEntry> _audit = [];

  /// The label of [transactionId], or null if it has none.
  FakeLabel? labelFor(int transactionId) => _labels[transactionId];

  /// Every labeled transaction, for the customer report's history (HU-09).
  Iterable<int> get labeledTransactionIds => _labels.keys;

  /// The changes to the label of [transactionId], newest first.
  List<FakeAuditEntry> auditFor(int transactionId) => UnmodifiableListView(
    _audit.reversed.where((entry) => entry.transactionId == transactionId),
  );

  /// Saves the label of one transaction.
  ///
  /// Throws a [Failure] if [transactionId] is in [failingTransactionIds].
  Future<FakeLabel> saveLabel({
    required int transactionId,
    required LabelValues values,
    required String analystId,
    required String analystName,
  }) async {
    await _prepareWrite([transactionId]);
    return _writeLabel(
      transactionId: transactionId,
      values: values,
      analystId: analystId,
      analystName: analystName,
      now: _clock(),
    );
  }

  /// Saves the same label on every transaction, and returns how many already had one.
  ///
  /// One ID in [failingTransactionIds] rejects them all.
  Future<int> saveLabels({
    required Iterable<int> transactionIds,
    required LabelValues values,
    required String analystId,
    required String analystName,
  }) async {
    final ids = transactionIds.toSet();
    await _prepareWrite(ids);
    final overwritten = ids.where(_labels.containsKey).length;
    final now = _clock();
    for (final id in ids) {
      _writeLabel(
        transactionId: id,
        values: values,
        analystId: analystId,
        analystName: analystName,
        now: now,
      );
    }
    return overwritten;
  }

  /// Waits like an RPC, then rejects the write if it must fail.
  Future<void> _prepareWrite(Iterable<int> transactionIds) async {
    await Future<void>.delayed(delay);
    final failing = transactionIds.where(failingTransactionIds.contains);
    if (failing.isNotEmpty) {
      throw Failure.unknown(message: 'Simulated save error: ${failing.first}');
    }
  }

  FakeLabel _writeLabel({
    required int transactionId,
    required LabelValues values,
    required String analystId,
    required String analystName,
    required DateTime now,
  }) {
    final previous = _labels[transactionId];
    final label = FakeLabel(
      transactionId: transactionId,
      values: values,
      analystId: analystId,
      analystName: analystName,
      createdAt: previous?.createdAt ?? now,
      updatedAt: now,
      version: (previous?.version ?? 0) + 1,
    );
    _labels[transactionId] = label;
    _audit.add(
      FakeAuditEntry(
        action: previous == null
            ? AuditAction.createLabel
            : AuditAction.updateLabel,
        analystId: analystId,
        analystName: analystName,
        createdAt: now,
        transactionId: transactionId,
        oldValue: previous == null ? null : _auditValues(previous.values),
        newValue: _auditValues(values),
      ),
    );
    return label;
  }

  Map<String, Object?> _auditValues(LabelValues values) => {
    'verdict': values.verdict.dbValue,
    'confidence': values.confidence.dbValue,
    'severity': values.severity?.dbValue,
    'justification': values.justification,
    'fraud_types': [for (final type in values.fraudTypes) type.dbValue],
  };
}

/// The fake labels of the app without a backend. Kept alive: they must outlive every
/// screen, and every analyst who signs in while the app is open sees them.
final fakeLabelsProvider = Provider<FakeLabels>(
  (ref) => FakeLabels(),
  name: 'fakeLabelsProvider',
);
