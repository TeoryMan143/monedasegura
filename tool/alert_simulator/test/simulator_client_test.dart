import 'dart:convert';

import 'package:alert_simulator/src/simulator_client.dart';
import 'package:alert_simulator/src/simulator_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:monedasegura/core/domain/fraud_type.dart';

/// What simulate_ai_alert() returns.
const alertJson = {
  'id': '6a49e53e-31c0-fc44-de97-e24ecda6029a',
  'code': 'AL-2731',
  'score': 87,
  'suggested_type': 'PHI',
  'customer_id': '44a3609a-c682-fdb4-8461-3f7380911cfa',
  'customer_name': 'Elena Contreras Rojas',
  'transaction_id': 69539,
  'summary': r'Transferencia de $ 4.200.000 a un beneficiario nuevo, 6,3× el promedio.',
  'reasons': 3,
  'notified_analysts': 7,
  'generated_at': '2026-11-28T15:30:00+00:00',
};

/// A JWT whose payload is {"role":"anon"}: the app's legacy key.
const anonJwt = 'eyJhbGciOiJIUzI1NiJ9.eyJyb2xlIjoiYW5vbiJ9.c2ln';

void main() {
  final url = Uri.parse('https://abc.supabase.co');
  late List<http.Request> sent;

  SimulatorClient client(
    http.Response Function(http.Request) respond, {
    String key = 'sb_secret_123',
  }) {
    sent = [];
    return SimulatorClient(
      SimulatorConfig(url: url, serviceKey: key),
      MockClient((request) async {
        sent.add(request);
        return respond(request);
      }),
    );
  }

  http.Response error(int status, String code, String message) =>
      http.Response(jsonEncode({'code': code, 'message': message}), status);

  test('calls the RPC once and reads the new alert', () async {
    final alert = await client((_) => http.Response(jsonEncode(alertJson), 200))
        .simulate();

    expect(sent.single.method, 'POST');
    expect(sent.single.url.path, '/rest/v1/rpc/simulate_ai_alert');
    expect(alert.code, 'AL-2731');
    expect(alert.score, 87);
    expect(alert.suggestedType, FraudType.phishing);
    expect(alert.notifiedAnalysts, 7);
  });

  test('a secret key goes only in apikey', () async {
    await client((_) => http.Response(jsonEncode(alertJson), 200)).simulate();

    expect(sent.single.headers['apikey'], 'sb_secret_123');
    expect(sent.single.headers.containsKey('Authorization'), isFalse);
  });

  test('a legacy service_role JWT also goes in Authorization', () async {
    await client(
      (_) => http.Response(jsonEncode(alertJson), 200),
      key: 'eyJ.service.jwt',
    ).simulate();

    expect(sent.single.headers['Authorization'], 'Bearer eyJ.service.jwt');
  });

  group('each failure has its kind', () {
    Future<SimulatorFailureKind> kindOf(http.Response response) async {
      try {
        await client((_) => response).simulate();
      } on SimulatorFailure catch (failure) {
        return failure.kind;
      }
      fail('simulate() did not fail');
    }

    test('a missing function', () async {
      expect(
        await kindOf(error(404, 'PGRST202', 'Could not find the function')),
        SimulatorFailureKind.functionMissing,
      );
    });

    test('a key that is not the service key', () async {
      expect(
        await kindOf(error(401, '42501', 'permission denied for function')),
        SimulatorFailureKind.unauthorized,
      );
    });

    test('the seed generator is not installed', () async {
      expect(
        await kindOf(error(400, 'P0001', 'seed_not_installed')),
        SimulatorFailureKind.seedMissing,
      );
    });

    test('no transaction is left to alert on', () async {
      expect(
        await kindOf(error(400, 'P0001', 'no_candidate_transaction')),
        SimulatorFailureKind.noCandidate,
      );
    });

    test('anything else', () async {
      expect(
        await kindOf(http.Response('boom', 500)),
        SimulatorFailureKind.unknown,
      );
    });
  });

  group('SimulatorConfig', () {
    test('reads the URL and the key from the environment', () {
      final (:config, :missing) = SimulatorConfig.fromEnvironment({
        'SUPABASE_URL': 'https://abc.supabase.co',
        'SUPABASE_SERVICE_ROLE_KEY': 'sb_secret_123',
      });

      expect(missing, isEmpty);
      expect(config!.host, 'abc.supabase.co');
    });

    test('lists what is missing', () {
      final (:config, :missing) = SimulatorConfig.fromEnvironment({});

      expect(config, isNull);
      expect(missing, ['SUPABASE_URL', 'SUPABASE_SERVICE_ROLE_KEY']);
    });

    test('the placeholders of the guide count as missing', () {
      final (:config, :missing) = SimulatorConfig.fromEnvironment({
        'SUPABASE_URL': 'https://<ref>.supabase.co',
        'SUPABASE_SERVICE_ROLE_KEY': '<clave secret o service_role>',
      });

      expect(config, isNull);
      expect(missing, ['SUPABASE_URL', 'SUPABASE_SERVICE_ROLE_KEY']);
    });

    test('tells the app keys apart from the service key', () {
      SimulatorConfig withKey(String key) =>
          SimulatorConfig(url: url, serviceKey: key);

      expect(withKey('sb_publishable_123').looksPublishable, isTrue);
      expect(withKey(anonJwt).looksPublishable, isTrue);
      expect(withKey('sb_secret_123').looksPublishable, isFalse);
    });
  });
}
