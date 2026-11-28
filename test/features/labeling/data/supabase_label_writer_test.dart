import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monedasegura/core/demo/demo_cases.dart';
import 'package:monedasegura/core/domain/catalog_models.dart';
import 'package:monedasegura/core/domain/confidence_level.dart';
import 'package:monedasegura/core/domain/fraud_type.dart';
import 'package:monedasegura/core/domain/severity.dart';
import 'package:monedasegura/core/domain/verdict.dart';
import 'package:monedasegura/core/errors/failure.dart';
import 'package:monedasegura/features/labeling/data/label_writer.dart';
import 'package:monedasegura/features/labeling/domain/label_form.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A row of `labels` as [SupabaseLabelWriter] reads it back after saving.
final _labelRow = <String, dynamic>{
  'verdict': 'fraud',
  'confidence': 4,
  'severity': 'high',
  'justification': null,
  'updated_at': '2026-11-28T18:53:23.096844+00:00',
  'analysts': {'full_name': 'Analista Demo'},
  'label_fraud_types': [
    {
      'fraud_types': {'code': 'CLO'},
    },
  ],
};

const _catalog = [
  CatalogFraudType(
    id: 1,
    code: 'CLO',
    name: 'Clonación',
    description: '',
    colorHex: '#000000',
  ),
  CatalogFraudType(
    id: 4,
    code: 'SIM',
    name: 'SIM swap',
    description: '',
    colorHex: '#000000',
  ),
];

const _fraud = LabelForm(
  verdict: Verdict.fraud,
  confidence: ConfidenceLevel.veryHigh,
  severity: Severity.high,
  fraudTypes: [FraudType.clonedCard, FraudType.simSwap],
);

void main() {
  // A loopback server answers as PostgREST would, so the tests check the real requests
  // of the SDK without leaving the machine.
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseLabelWriter writer;
  late List<({String path, Map<String, String> query, Object? body})> requests;
  var rpcStatus = HttpStatus.ok;
  late Object rpcBody;

  setUp(() async {
    requests = [];
    rpcStatus = HttpStatus.ok;
    rpcBody = 0;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((incoming) async {
      final text = await utf8.decoder.bind(incoming).join();
      requests.add((
        path: incoming.uri.path,
        query: incoming.uri.queryParameters,
        body: text.isEmpty ? null : jsonDecode(text),
      ));
      final isRpc = incoming.uri.path.startsWith('/rest/v1/rpc/');
      incoming.response
        ..statusCode = isRpc ? rpcStatus : HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(isRpc ? rpcBody : _labelRow));
      await incoming.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    writer = SupabaseLabelWriter(client, fraudTypes: () async => _catalog);
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  Map<String, dynamic> rpcParams() =>
      requests.firstWhere((r) => r.path.endsWith('/label_transactions')).body!
          as Map<String, dynamic>;

  Future<int> saveMany(Set<int> ids, LabelForm form) => writer.saveMany(
    transactionIds: ids,
    form: form,
    analystId: 'a1',
    analystName: 'Analista Demo',
  );

  test('saves one label and reads it back from labels', () async {
    final saved = await writer.save(
      transactionId: 69539,
      form: _fraud,
      analystId: 'a1',
      analystName: 'Analista Demo',
    );

    expect(rpcParams(), {
      'p_transaction_ids': [69539],
      'p_verdict': 'fraud',
      'p_confidence': 4,
      'p_fraud_type_ids': [1, 4],
      'p_severity': 'high',
      'p_justification': null,
    });
    final read = requests.last;
    expect(read.path, '/rest/v1/labels');
    expect(read.query['transaction_id'], 'eq.69539');
    expect(saved.verdict, Verdict.fraud);
    expect(saved.analystName, 'Analista Demo');
    expect(saved.fraudTypes, [FraudType.clonedCard]);
  });

  test('saving several returns how many already had a label', () async {
    rpcBody = 2;

    final replaced = await saveMany({1, 2, 12}, _fraud);

    expect(replaced, 2);
    expect(rpcParams()['p_transaction_ids'], [1, 2, 12]);
    // The bulk save does not read the labels back.
    expect(requests, hasLength(1));
  });

  test('No fraude sends no fraud types and no severity', () async {
    await saveMany({1}, _fraud.copyWith(verdict: Verdict.notFraud));

    expect(rpcParams()['p_verdict'], 'not_fraud');
    expect(rpcParams()['p_fraud_type_ids'], isEmpty);
    expect(rpcParams()['p_severity'], isNull);
  });

  test('Incierto sends its trimmed justification', () async {
    await saveMany(
      {2},
      const LabelForm(
        verdict: Verdict.uncertain,
        confidence: ConfidenceLevel.low,
        justification: '  No es claro el patrón  ',
      ),
    );

    expect(rpcParams()['p_verdict'], 'uncertain');
    expect(rpcParams()['p_confidence'], 1);
    expect(rpcParams()['p_justification'], 'No es claro el patrón');
  });

  test('the failing demo case goes to the database like any other', () async {
    await saveMany({DemoCases.failingTransactionId}, _fraud);

    expect(rpcParams()['p_transaction_ids'], [DemoCases.failingTransactionId]);
  });

  test('a rule the database rejects arrives as its validation key', () async {
    rpcStatus = HttpStatus.badRequest;
    rpcBody = {
      'code': 'P0001',
      'message': 'justification_required',
      'details': null,
      'hint': null,
    };

    await expectLater(
      saveMany({2}, _fraud),
      throwsA(
        isA<ValidationFailure>().having(
          (failure) => failure.key,
          'key',
          'justification_required',
        ),
      ),
    );
  });

  test(
    'a form without verdict or confidence never reaches the database',
    () async {
      await expectLater(
        saveMany({1}, const LabelForm(verdict: Verdict.fraud)),
        throwsA(isA<Failure>()),
      );
      expect(requests, isEmpty);
    },
  );
}
