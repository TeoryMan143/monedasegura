import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monedasegura/core/domain/alert_status.dart';
import 'package:monedasegura/core/domain/confidence_level.dart';
import 'package:monedasegura/core/domain/fraud_type.dart';
import 'package:monedasegura/core/domain/severity.dart';
import 'package:monedasegura/core/domain/verdict.dart';
import 'package:monedasegura/core/errors/failure.dart';
import 'package:monedasegura/core/local_writes/local_writes_models.dart';
import 'package:monedasegura/core/local_writes/local_writes_store.dart';
import 'package:monedasegura/features/alerts/data/alerts_repository.dart';
import 'package:monedasegura/features/alerts/domain/alerts_query.dart';
import 'package:monedasegura/features/alerts/domain/resolve_alert_input.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _row({String id = 'a1', String status = 'pending'}) => {
  'id': id,
  'code': 'AL-1042',
  'customer_id': 'c1',
  'score': 92,
  'summary': 'Monto 8,2× el promedio de 90 días',
  'status': status,
  'generated_at': '2026-11-05T14:30:00+00:00',
  'resolved_by': null,
  'resolved_at': null,
  'customers': {'first_names': 'Juan', 'last_names': 'Pérez'},
  'suggested_type': {'code': 'ATO'},
  'final_type': null,
  'resolver': null,
};

Map<String, dynamic> _detailRow() => {
  ..._row(),
  'account_id': null,
  'model_version': 'v2.1',
  'ai_alert_reasons': [
    {
      'id': 'r1',
      'position': 1,
      'weight': 0.6,
      'title': 'A',
      'evidence': 'e1',
      'metric': null,
    },
  ],
  'ai_alert_transactions': [
    {
      'is_primary': true,
      'transactions': {
        'id': 12,
        'code': 'TX-12',
        'amount': 125500.5,
        'currency_code': 'MXN',
      },
    },
  ],
};

void main() {
  // A loopback server records what PostgREST would receive, so the tests check the real
  // query of the SDK without leaving the machine.
  late HttpServer server;
  late SupabaseClient client;
  late LocalWritesStore localWrites;
  late AlertsRepository repository;
  late Uri? request;
  late Map<String, String> requestHeaders;
  late String method;
  late String requestBody;
  late int requestCount;
  var status = HttpStatus.partialContent;
  late String body;
  // When set, a page that starts past it answers as PostgREST does.
  int? rows;

  setUp(() async {
    status = HttpStatus.partialContent;
    body = jsonEncode([_row()]);
    request = null;
    requestCount = 0;
    rows = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((incoming) async {
      request = incoming.uri;
      method = incoming.method;
      requestCount++;
      requestHeaders = {
        'prefer': incoming.headers.value('prefer') ?? '',
        'accept': incoming.headers.value('accept') ?? '',
      };
      requestBody = await utf8.decoder.bind(incoming).join();
      final offset = int.parse(incoming.uri.queryParameters['offset'] ?? '0');
      final pastEnd = rows != null && offset > rows!;
      incoming.response
        ..statusCode = pastEnd
            ? HttpStatus.requestedRangeNotSatisfiable
            : status
        ..headers.contentType = ContentType.json
        ..headers.set('content-range', '0-0/${rows ?? 37}')
        ..write(
          pastEnd
              ? jsonEncode({
                  'code': 'PGRST103',
                  'message': 'Requested range not satisfiable',
                })
              : body,
        );
      await incoming.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    localWrites = LocalWritesStore(delay: Duration.zero);
    repository = AlertsRepository(client, localWrites);
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  Map<String, String> params() => request!.queryParameters;

  List<String> allOf(String name) => request!.queryParametersAll[name] ?? [];

  Future<void> resolveInSession(String alertId, AlertStatus resolution) =>
      localWrites.resolveAlert(
        alertId: alertId,
        status: resolution,
        transactionIds: const [],
        values: const LabelValues(
          verdict: Verdict.fraud,
          confidence: ConfidenceLevel.high,
        ),
        analystId: 'an1',
        analystName: 'Laura Gómez',
      );

  group('list', () {
    test(
      'reads the pending inbox, highest score first, with its total',
      () async {
        final page = await repository.list(const AlertsQuery());

        expect(request!.path, '/rest/v1/ai_alerts');
        expect(page.total, 37);
        expect(page.items.single.code, 'AL-1042');
        expect(page.items.single.customerName, 'Juan Pérez');
        expect(requestHeaders['prefer'], contains('count=exact'));
        expect(params()['status'], 'eq.pending');
        expect(
          params()['order'],
          'score.desc.nullslast,generated_at.desc.nullslast,id.desc.nullslast',
        );
      },
    );

    test('asks the server for the page, not for the whole list', () async {
      await repository.list(const AlertsQuery(page: 3, pageSize: 50));

      expect(params()['offset'], '100');
      expect(params()['limit'], '50');
    });

    test('a page past the end comes back empty with the total', () async {
      rows = 20;

      final page = await repository.list(
        const AlertsQuery(page: 2, minScore: 80),
      );

      expect(page.items, isEmpty);
      expect(page.total, 20);
      // The total comes from the first page, with the same filters.
      expect(requestCount, 2);
      expect(params()['offset'], '0');
      expect(params()['score'], 'gte.80');
    });

    test('the score and the suggested type filter in the query', () async {
      await repository.list(
        const AlertsQuery(minScore: 80, suggestedType: FraudType.simSwap),
      );

      expect(params()['score'], 'gte.80');
      expect(params()['suggested_type.code'], 'eq.SIM');
      expect(
        params()['select'],
        contains('fraud_types!suggested_type_id!inner'),
      );
    });

    test('without a suggested type the embedded row is not required', () async {
      await repository.list(const AlertsQuery());

      expect(params()['select'], isNot(contains('!inner')));
    });

    test('a resolved status is filtered by the database', () async {
      await repository.list(const AlertsQuery(status: AlertStatus.rejected));

      expect(params()['status'], 'eq.rejected');
    });

    test('alerts resolved in the session leave the pending inbox', () async {
      await resolveInSession('a1', AlertStatus.confirmed);
      await resolveInSession('a2', AlertStatus.rejected);

      await repository.list(const AlertsQuery());

      expect(params()['status'], 'eq.pending');
      expect(params()['id'], 'not.in.(a1,a2)');
    });

    test('alerts resolved in the session join their new status', () async {
      await resolveInSession('a1', AlertStatus.confirmed);
      await resolveInSession('a2', AlertStatus.rejected);

      await repository.list(const AlertsQuery(status: AlertStatus.confirmed));

      expect(allOf('or'), ['(status.eq.confirmed,id.in.(a1))']);
      expect(params().containsKey('status'), isFalse);
    });

    test('shows the status of the session over the pending one', () async {
      await resolveInSession('a1', AlertStatus.confirmed);

      final page = await repository.list(
        const AlertsQuery(status: AlertStatus.confirmed),
      );

      final alert = page.items.single;
      expect(alert.status, AlertStatus.confirmed);
      expect(alert.resolvedByName, 'Laura Gómez');
      expect(alert.resolvedAt, isNotNull);
    });

    test('a database error becomes a Failure', () async {
      status = HttpStatus.forbidden;
      body = jsonEncode({'code': '42501', 'message': 'permission denied'});

      expect(
        repository.list(const AlertsQuery()),
        throwsA(isA<ForbiddenFailure>()),
      );
    });
  });

  group('getById', () {
    test('reads the alert with its reasons and transactions', () async {
      status = HttpStatus.ok;
      body = jsonEncode([_detailRow()]);

      final detail = await repository.getById('a1');

      expect(request!.path, '/rest/v1/ai_alerts');
      expect(params()['id'], 'eq.a1');
      expect(detail.alert.code, 'AL-1042');
      expect(detail.modelVersion, 'v2.1');
      expect(detail.reasons.single.alertId, 'a1');
      expect(detail.transactions.single.transactionId, 12);
    });

    test('throws notFound when there is no such alert', () async {
      status = HttpStatus.ok;
      body = jsonEncode([]);

      expect(repository.getById('nope'), throwsA(isA<NotFoundFailure>()));
    });

    test('shows the status of the session', () async {
      status = HttpStatus.ok;
      body = jsonEncode([_detailRow()]);
      await resolveInSession('a1', AlertStatus.rejected);

      final detail = await repository.getById('a1');

      expect(detail.alert.status, AlertStatus.rejected);
      expect(detail.alert.finalType, isNull);
      expect(detail.alert.resolvedBy, 'an1');
    });
  });

  group('resolve', () {
    const reclassify = ResolveAlertInput(
      alertId: 'a1',
      action: ResolveAlertAction.reclassify,
      finalTypeId: 7,
      confidence: ConfidenceLevel.high,
      severity: Severity.high,
      justification: 'Lo engañaron por teléfono.',
      excludedTransactionIds: [12],
    );

    // What `resolve_alert` returns: the alert row, which the app does not read.
    void answerResolved() {
      status = HttpStatus.ok;
      body = jsonEncode({'id': 'a1', 'status': 'reclassified'});
    }

    void answerWithError(String code, String message) {
      status = HttpStatus.badRequest;
      body = jsonEncode({'code': code, 'message': message});
    }

    Map<String, dynamic> sent() =>
        jsonDecode(requestBody) as Map<String, dynamic>;

    test('calls resolve_alert with everything the dialog sends', () async {
      answerResolved();

      await repository.resolve(reclassify);

      expect(method, 'POST');
      expect(request!.path, '/rest/v1/rpc/resolve_alert');
      expect(sent(), {
        'p_alert_id': 'a1',
        'p_action': 'reclassified',
        'p_confidence': 3,
        'p_final_type_id': 7,
        'p_severity': 'high',
        'p_justification': 'Lo engañaron por teléfono.',
        'p_excluded_transaction_ids': [12],
      });
    });

    test('rejecting sends no type and no severity', () async {
      answerResolved();

      await repository.resolve(
        const ResolveAlertInput(
          alertId: 'a1',
          action: ResolveAlertAction.reject,
          confidence: ConfidenceLevel.veryHigh,
          justification: 'El cliente reconoce la compra.',
        ),
      );

      expect(sent()['p_action'], 'rejected');
      expect(sent()['p_final_type_id'], isNull);
      expect(sent()['p_severity'], isNull);
      expect(sent()['p_excluded_transaction_ids'], isEmpty);
    });

    // The database checks the status under a lock, and the label is in the database.
    test('makes one request and keeps nothing in memory', () async {
      answerResolved();

      await repository.resolve(reclassify);

      expect(requestCount, 1);
      expect(localWrites.alertStatusFor('a1'), isNull);
      expect(localWrites.labelFor(11), isNull);
    });

    Future<void> expectFailure(String key, Matcher failure) async {
      answerWithError('P0001', key);
      await expectLater(repository.resolve(reclassify), throwsA(failure));
    }

    test('the second analyst gets a conflict', () async {
      await expectFailure(
        'alert_already_resolved',
        isA<ConflictFailure>().having(
          (failure) => failure.key,
          'key',
          'alert_already_resolved',
        ),
      );
    });

    test('throws notFound when there is no such alert', () async {
      await expectFailure('alert_not_found', isA<NotFoundFailure>());
    });

    test('a rule the database rejects keeps its key', () async {
      await expectFailure(
        'final_type_must_differ',
        isA<ValidationFailure>().having(
          (failure) => failure.key,
          'key',
          'final_type_must_differ',
        ),
      );
    });

    test('a caller that is not an analyst is forbidden', () async {
      status = HttpStatus.forbidden;
      body = jsonEncode({'code': '42501', 'message': 'permission denied'});

      await expectLater(
        repository.resolve(reclassify),
        throwsA(isA<ForbiddenFailure>()),
      );
    });
  });
}
