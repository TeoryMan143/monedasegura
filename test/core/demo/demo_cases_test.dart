import 'package:flutter_test/flutter_test.dart';
import 'package:monedasegura/core/demo/demo_cases.dart';
import 'package:monedasegura/core/domain/confidence_level.dart';
import 'package:monedasegura/core/domain/verdict.dart';
import 'package:monedasegura/core/errors/failure.dart';
import 'package:monedasegura/core/fake_backend/fake_labels.dart';
import 'package:monedasegura/core/fake_backend/fake_labels_models.dart';

const notFraud = LabelValues(
  verdict: Verdict.notFraud,
  confidence: ConfidenceLevel.medium,
  justification: 'Compra habitual',
);

void main() {
  final labels = FakeLabels(delay: Duration.zero);

  test('the default fake labels fail only on the demo transaction', () async {
    await expectLater(
      labels.saveLabel(
        transactionId: DemoCases.failingTransactionId,
        values: notFraud,
        analystId: 'a1',
        analystName: 'Analista a1',
      ),
      throwsA(isA<Failure>()),
    );
  });

  test(
    'the structuring batch saves, since the failing transaction is not in it',
    () async {
      expect(
        DemoCases.structuringTransactionIds,
        isNot(contains(DemoCases.failingTransactionId)),
      );
      await labels.saveLabels(
        transactionIds: DemoCases.structuringTransactionIds,
        values: notFraud,
        analystId: 'a1',
        analystName: 'Analista a1',
      );
      expect(
        DemoCases.structuringTransactionIds.map(labels.labelFor),
        everyElement(isNotNull),
      );
    },
  );
}
