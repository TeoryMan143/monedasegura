import '../../../core/errors/failure.dart';
import '../domain/label_form.dart';
import '../domain/label_rules.dart';

/// The Spanish text of each rule the database enforces on a label, shared by N-02
/// (HU-04), A-03 (HU-05) and A-06 (HU-08). Null for a key that is not a label rule.
String? labelRuleMessage(String key) => switch (key) {
  LabelRuleKey.fraudTypeRequired => 'Elige al menos un tipo de fraude.',
  LabelRuleKey.finalTypeMustDiffer =>
    'Elige un tipo distinto del que sugirió la IA.',
  LabelRuleKey.severityRequired => 'Elige una severidad.',
  LabelRuleKey.severityNotAllowed =>
    'Una etiqueta de no fraude no lleva severidad.',
  LabelRuleKey.justificationRequired =>
    'Escribe una justificación: esta etiqueta la necesita.',
  LabelRuleKey.invalidAction => 'Elige Confirmar, Rechazar o Reclasificar.',
  _ => null,
};

/// The text of the label rule the database rejected in [failure], or null when
/// [failure] is something else (no connection, a conflict…).
String? rejectedRuleMessage(Failure? failure) => switch (failure) {
  ValidationFailure(:final key) => labelRuleMessage(key),
  _ => null,
};

/// The field the database rejected in [failure], or null.
LabelField? rejectedField(Failure? failure) => switch (failure) {
  ValidationFailure(:final key) => labelFieldOfRule(key),
  _ => null,
};

/// [errors] of the form plus the one the database put on a field when it rejected the
/// save, so the form shows it under that field. The form's own error wins on the same
/// field: it is the more specific one.
Map<LabelField, String> withRejectedField(
  Map<LabelField, String> errors,
  Failure? failure,
) {
  final field = rejectedField(failure);
  final message = rejectedRuleMessage(failure);
  if (field == null || message == null) return errors;
  return {field: message, ...errors};
}

/// Whether changing [field] answers the rule the database rejected in [failure]: then
/// the form drops the failure, so the error under the field does not stay once fixed.
bool answersRejection(Failure? failure, LabelField field) =>
    rejectedField(failure) == field;
