import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'simulated_alert.dart';
import 'simulator_config.dart';

/// Why a call to `simulate_ai_alert()` failed. The screen words each one in Spanish.
enum SimulatorFailureKind {
  /// The key is not a service key (anon / publishable) or was revoked.
  unauthorized,

  /// The migration with the function is not applied to this project.
  functionMissing,

  /// `seed_not_installed`: the function needs supabase/seed/generator.sql.
  seedMissing,

  /// `no_candidate_transaction`: no recent transaction is left without an alert.
  noCandidate,

  /// No connection to the project.
  network,

  /// Anything else; [SimulatorFailure.detail] says what.
  unknown,
}

class SimulatorFailure implements Exception {
  const SimulatorFailure(this.kind, {this.detail});

  /// Reads the PostgREST error body (`{code, message}`) of a failed call.
  factory SimulatorFailure.fromResponse(int status, String body) {
    String? code;
    String? message;
    try {
      final json = jsonDecode(body);
      if (json is Map<String, dynamic>) {
        code = json['code'] as String?;
        message = json['message'] as String?;
      }
    } on FormatException {
      message = body;
    }
    final kind = switch ((status, code, message)) {
      (_, 'PGRST202', _) || (404, _, _) => SimulatorFailureKind.functionMissing,
      (_, '42501', _) ||
      (401 || 403, _, _) => SimulatorFailureKind.unauthorized,
      (_, _, 'seed_not_installed') => SimulatorFailureKind.seedMissing,
      (_, _, 'no_candidate_transaction') => SimulatorFailureKind.noCandidate,
      _ => SimulatorFailureKind.unknown,
    };
    return SimulatorFailure(
      kind,
      detail: '[$status ${code ?? '-'}] ${message ?? ''}',
    );
  }

  final SimulatorFailureKind kind;

  /// For the log line under the message, never the only thing shown.
  final String? detail;

  @override
  String toString() => 'SimulatorFailure($kind, $detail)';
}

/// Calls `public.simulate_ai_alert()` through the REST API with the service key.
class SimulatorClient {
  SimulatorClient(this._config, this._http);

  final SimulatorConfig _config;
  final http.Client _http;

  /// Raises one new pending alert and returns it.
  Future<SimulatedAlert> simulate() async {
    final http.Response response;
    try {
      response = await _http
          .post(
            _config.url.resolve('/rest/v1/rpc/simulate_ai_alert'),
            headers: {
              'apikey': _config.serviceKey,
              // A new secret key is not a JWT and must not go in Authorization.
              if (_config.isJwt)
                'Authorization': 'Bearer ${_config.serviceKey}',
              'Content-Type': 'application/json',
            },
            body: '{}',
          )
          .timeout(const Duration(seconds: 30));
    } on SocketException catch (error) {
      throw SimulatorFailure(SimulatorFailureKind.network, detail: '$error');
    } on TimeoutException catch (error) {
      throw SimulatorFailure(SimulatorFailureKind.network, detail: '$error');
    } on http.ClientException catch (error) {
      throw SimulatorFailure(SimulatorFailureKind.network, detail: '$error');
    }
    if (response.statusCode != 200) {
      throw SimulatorFailure.fromResponse(response.statusCode, response.body);
    }
    // A reply the tool cannot read must say so on screen, not only in the console.
    try {
      return SimulatedAlert.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } on Object catch (error) {
      throw SimulatorFailure(
        SimulatorFailureKind.unknown,
        detail: 'Respuesta inesperada ($error): ${response.body}',
      );
    }
  }
}
