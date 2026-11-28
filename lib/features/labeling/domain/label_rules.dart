import 'label_form.dart';

/// Keys the database raises when it rejects a label, in `label_transactions` (N-02, A-03)
/// and `resolve_alert` (A-06). See `supabase/migrations/*_rpc_error_keys.sql`.
abstract final class LabelRuleKey {
  static const fraudTypeRequired = 'fraud_type_required';
  static const severityRequired = 'severity_required';
  static const severityNotAllowed = 'severity_not_allowed';
  static const justificationRequired = 'justification_required';

  /// A-06 «Reclasificar» with the type the AI suggested.
  static const finalTypeMustDiffer = 'final_type_must_differ';

  /// A-06 with an action that is not Confirmar, Rechazar or Reclasificar.
  static const invalidAction = 'invalid_action';
}

/// The field of the label form a rule [key] is about, so the form shows the error under
/// it. Null for a key that is not about one field, such as [LabelRuleKey.invalidAction].
LabelField? labelFieldOfRule(String key) => switch (key) {
  LabelRuleKey.fraudTypeRequired ||
  LabelRuleKey.finalTypeMustDiffer => LabelField.fraudTypes,
  LabelRuleKey.severityRequired ||
  LabelRuleKey.severityNotAllowed => LabelField.severity,
  LabelRuleKey.justificationRequired => LabelField.justification,
  _ => null,
};
