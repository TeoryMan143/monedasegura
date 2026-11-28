import 'package:monedasegura/core/domain/fraud_type.dart';

/// An alert raised by `simulate_ai_alert()`, as the function returns it.
class SimulatedAlert {
  const SimulatedAlert({
    required this.id,
    required this.code,
    required this.score,
    required this.suggestedType,
    required this.customerName,
    required this.transactionId,
    required this.summary,
    required this.reasons,
    required this.notifiedAnalysts,
    required this.generatedAt,
  });

  factory SimulatedAlert.fromJson(Map<String, dynamic> json) => SimulatedAlert(
    id: json['id'] as String,
    code: json['code'] as String,
    score: json['score'] as int,
    suggestedType: FraudType.fromDb(json['suggested_type'] as String),
    customerName: json['customer_name'] as String,
    transactionId: json['transaction_id'] as int,
    summary: json['summary'] as String,
    reasons: json['reasons'] as int,
    notifiedAnalysts: json['notified_analysts'] as int,
    generatedAt: DateTime.parse(json['generated_at'] as String).toLocal(),
  );

  final String id;

  /// `AL-2731`.
  final String code;

  /// 0 to 100.
  final int score;
  final FraudType suggestedType;
  final String customerName;
  final int transactionId;
  final String summary;

  /// How many reasons it has (2 to 5).
  final int reasons;

  /// Notifications the `notify_new_alert` trigger created: one per analyst.
  final int notifiedAnalysts;
  final DateTime generatedAt;
}
