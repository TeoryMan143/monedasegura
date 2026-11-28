import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monedasegura/core/domain/audit_action.dart';
import 'package:monedasegura/core/domain/catalog_models.dart';
import 'package:monedasegura/core/domain/fraud_type.dart';
import 'package:monedasegura/features/audit/data/audit_repository.dart';
import 'package:monedasegura/features/audit/domain/audit_change.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Rows as the triggers write them (to_jsonb(old) and to_jsonb(new)), taken from the
// seeded database: AL-2496 confirmed by Andrés Martínez, which labeled TX-77440 in the
// same transaction, and a later edit of that label.
const _alertId = '1bc220ca-e621-4cd2-451e-ec9bc1728b6c';
const _resolvedAt = '2026-11-07T08:40:08.621645+00:00';

Map<String, dynamic> _alert(String status, {int? finalTypeId}) => {
  'id': _alertId,
  'code': 'AL-2496',
  'score': 92,
  'status': status,
  'summary':
      '5 compras no presenciales de madrugada en comercios sin historial.',
  'account_id': '31b19d16-505f-5565-8da0-a4e2f46bccf8',
  'customer_id': 'f9b78599-1777-7c4a-0d00-fec48f52b2b7',
  'resolved_at': status == 'pending' ? null : _resolvedAt,
  'resolved_by': status == 'pending'
      ? null
      : 'a0000000-0000-4000-8000-000000000003',
  'generated_at': '2026-11-07T08:22:00+00:00',
  'final_type_id': finalTypeId,
  'model_version': 'ms-fraud-2.4.0',
  'suggested_type_id': 8,
};

Map<String, dynamic> _label({
  required int version,
  required int confidence,
  required String severity,
  String source = 'alert',
}) => {
  'id': 'd3d90186-9ff2-41c6-96de-c297c0365a45',
  'source': source,
  'verdict': 'fraud',
  'version': version,
  'alert_id': source == 'alert' ? _alertId : null,
  'severity': severity,
  'analyst_id': 'a0000000-0000-4000-8000-000000000003',
  'confidence': confidence,
  'created_at': _resolvedAt,
  'updated_at': _resolvedAt,
  'justification': null,
  'transaction_id': 77440,
};

final _labelRows = [
  {
    'id': 15560,
    'action': 'create_label',
    'analyst_id': 'a0000000-0000-4000-8000-000000000003',
    'old_value': null,
    'new_value': _label(version: 1, confidence: 3, severity: 'high'),
    'created_at': _resolvedAt,
    'analyst': {'full_name': 'Andrés Martínez'},
  },
  {
    'id': 20001,
    'action': 'update_label',
    'analyst_id': 'a0000000-0000-4000-8000-000000000004',
    'old_value': _label(version: 1, confidence: 3, severity: 'high'),
    'new_value': _label(
      version: 2,
      confidence: 4,
      severity: 'critical',
      source: 'manual',
    ),
    'created_at': '2026-11-08T14:02:11.5+00:00',
    'analyst': {'full_name': 'Juan Camilo Borrero'},
  },
];

final _alertRows = [
  {
    'id': 15559,
    'action': 'confirm_alert',
    'analyst_id': 'a0000000-0000-4000-8000-000000000003',
    'old_value': _alert('pending'),
    'new_value': _alert('confirmed', finalTypeId: 8),
    'created_at': _resolvedAt,
    'analyst': {'full_name': 'Andrés Martínez'},
  },
];

const _catalog = [
  CatalogFraudType(
    id: 8,
    code: 'CNR',
    name: 'Compra no reconocida',
    description: '',
    colorHex: '#000000',
  ),
];

void main() {
  // A loopback server answers as PostgREST would, so the tests check the real requests
  // of the SDK without leaving the machine.
  late HttpServer server;
  late SupabaseClient client;
  late AuditRepository repository;
  late List<Uri> requests;
  late List<dynamic> links;
  var catalogReads = 0;

  setUp(() async {
    requests = [];
    catalogReads = 0;
    links = [
      {
        'alert_id': _alertId,
        'ai_alerts': {
          'code': 'AL-2496',
          'score': 92,
          'generated_at': '2026-11-07T08:22:00+00:00',
        },
      },
    ];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((incoming) async {
      final uri = incoming.uri;
      requests.add(uri);
      final Object body = switch (uri.path) {
        '/rest/v1/ai_alert_transactions' => links,
        '/rest/v1/audit_log'
            when uri.queryParameters['entity'] == 'eq.ai_alerts' =>
          _alertRows,
        '/rest/v1/audit_log' => _labelRows,
        _ => const <Object>[],
      };
      incoming.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
      await incoming.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repository = AuditRepository(
      client,
      fraudTypes: () async {
        catalogReads++;
        return _catalog;
      },
    );
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  test('reads the label and alert rows once each, newest first', () async {
    final history = await repository.fetchLabelHistory(77440);

    // Same moment for the alert and the label it created: the higher id is newer.
    expect(history.entries.map((entry) => entry.action), [
      AuditAction.updateLabel,
      AuditAction.createLabel,
      AuditAction.confirmAlert,
    ]);
    expect(history.entries.map((entry) => entry.id), [20001, 15560, 15559]);
    expect(history.entries.any((entry) => entry.fromSession), isFalse);
    expect(history.alerts.single.code, 'AL-2496');

    final auditRequests = requests.where((r) => r.path == '/rest/v1/audit_log');
    expect(auditRequests, hasLength(2));
    expect(auditRequests.first.queryParameters['transaction_id'], 'eq.77440');
    expect(auditRequests.last.queryParameters['entity_id'], 'in.("$_alertId")');
    expect(auditRequests.first.queryParameters['select'], startsWith('id,'));
  });

  test('an edit shows only the label columns that changed', () async {
    final history = await repository.fetchLabelHistory(77440);

    // version, source, alert_id and the dates change too, but are not shown.
    expect(auditChanges(history.entries.first), [
      (field: 'Confianza', before: 'Alta', after: 'Muy alta'),
      (field: 'Severidad', before: 'Alta', after: 'Crítica'),
    ]);
  });

  test(
    'a label created by an alert reads the confidence as a number',
    () async {
      final history = await repository.fetchLabelHistory(77440);

      expect(auditChanges(history.entries[1]), [
        (field: 'Veredicto', before: 'Sin etiquetar', after: 'Fraude'),
        (field: 'Confianza', before: null, after: 'Alta'),
        (field: 'Severidad', before: null, after: 'Alta'),
      ]);
    },
  );

  test('a confirmed alert shows its status and final type', () async {
    final history = await repository.fetchLabelHistory(77440);
    final alert = history.entries.last;

    expect(alert.alertCode, 'AL-2496');
    expect(auditChanges(alert), [
      (field: 'Estado', before: 'Pendiente', after: 'Confirmada'),
      (
        field: 'Tipo final',
        before: null,
        after: FraudType.unrecognizedPurchase.label,
      ),
    ]);
  });

  test('without alerts it reads only the label rows and no catalog', () async {
    links = [];

    final history = await repository.fetchLabelHistory(77440);

    expect(history.entries, hasLength(2));
    expect(history.alerts, isEmpty);
    expect(requests.where((r) => r.path == '/rest/v1/audit_log'), hasLength(1));
    expect(catalogReads, 0);
  });
}
