import 'package:flutter_test/flutter_test.dart';
import 'package:monedasegura/core/errors/failure.dart';
import 'package:monedasegura/features/labeling/domain/label_form.dart';
import 'package:monedasegura/features/labeling/domain/label_rules.dart';
import 'package:monedasegura/features/labeling/presentation/label_rule_messages.dart';

void main() {
  const fieldRules = {
    LabelRuleKey.fraudTypeRequired: LabelField.fraudTypes,
    LabelRuleKey.finalTypeMustDiffer: LabelField.fraudTypes,
    LabelRuleKey.severityRequired: LabelField.severity,
    LabelRuleKey.severityNotAllowed: LabelField.severity,
    LabelRuleKey.justificationRequired: LabelField.justification,
  };

  test('each label rule belongs to its field of the form', () {
    for (final MapEntry(:key, :value) in fieldRules.entries) {
      expect(labelFieldOfRule(key), value, reason: key);
    }
    expect(labelFieldOfRule(LabelRuleKey.invalidAction), isNull);
    expect(labelFieldOfRule('anything_else'), isNull);
  });

  test('every rule key has a Spanish text; other keys do not', () {
    for (final key in [...fieldRules.keys, LabelRuleKey.invalidAction]) {
      expect(labelRuleMessage(key), isNotNull, reason: key);
    }
    expect(labelRuleMessage('alert_already_resolved'), isNull);
  });

  test('a rejected rule adds its message under its field', () {
    const failure = Failure.validation(key: 'severity_required');

    expect(withRejectedField(const {}, failure), {
      LabelField.severity: 'Elige una severidad.',
    });
  });

  test('the form keeps its own error when both are on the same field', () {
    const failure = Failure.validation(key: 'severity_not_allowed');
    const own = {LabelField.severity: 'Error del formulario.'};

    expect(withRejectedField(own, failure), own);
  });

  test('other failures add nothing', () {
    const errors = {LabelField.verdict: 'Elige un veredicto.'};

    for (final failure in const [
      null,
      Failure.network(),
      Failure.conflict(key: 'alert_already_resolved'),
      Failure.validation(key: 'invalid_action'),
    ]) {
      expect(withRejectedField(errors, failure), errors);
    }
  });

  test('only a change of the rejected field answers the rejection', () {
    const failure = Failure.validation(key: 'justification_required');

    expect(answersRejection(failure, LabelField.justification), isTrue);
    expect(answersRejection(failure, LabelField.confidence), isFalse);
    expect(answersRejection(null, LabelField.justification), isFalse);
  });

  test('the banner text names the rule, or is null for other failures', () {
    expect(
      rejectedRuleMessage(const Failure.validation(key: 'fraud_type_required')),
      'Elige al menos un tipo de fraude.',
    );
    expect(rejectedRuleMessage(const Failure.network()), isNull);
  });
}
