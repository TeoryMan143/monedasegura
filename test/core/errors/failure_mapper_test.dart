import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monedasegura/core/errors/failure.dart';
import 'package:monedasegura/core/errors/failure_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mapToFailure', () {
    test('keeps a Failure as is', () {
      expect(mapToFailure(const Failure.notFound()), const Failure.notFound());
    });

    test('maps RPC conflict keys to conflict', () {
      const e = PostgrestException(
        message: 'alert_already_resolved',
        code: 'P0001',
      );
      expect(
        mapToFailure(e),
        const Failure.conflict(key: 'alert_already_resolved'),
      );
    });

    test('maps other RPC keys to validation', () {
      const e = PostgrestException(
        message: 'justification_required',
        code: 'P0001',
      );
      expect(
        mapToFailure(e),
        const Failure.validation(key: 'justification_required'),
      );
    });

    test('maps RPC not-found keys to notFound', () {
      const e = PostgrestException(
        message: 'transaction_not_found',
        code: 'P0001',
      );
      expect(mapToFailure(e), const Failure.notFound());
    });

    test('maps RLS rejections to forbidden', () {
      const e = PostgrestException(message: 'denied', code: '42501');
      expect(mapToFailure(e), const Failure.forbidden());
    });

    test('maps an expired JWT to unauthorized', () {
      const e = PostgrestException(message: 'JWT expired', code: 'PGRST303');
      expect(mapToFailure(e), const Failure.unauthorized());
    });

    test('maps wrong credentials to invalidCredentials', () {
      const e = AuthException('Invalid', code: 'invalid_credentials');
      expect(mapToFailure(e), const Failure.invalidCredentials());
    });

    test('maps socket errors and timeouts to network', () {
      expect(
        mapToFailure(const SocketException('offline')),
        const Failure.network(),
      );
      expect(mapToFailure(TimeoutException('slow')), const Failure.network());
    });

    test('maps anything else to unknown', () {
      expect(mapToFailure(StateError('boom')), isA<UnknownFailure>());
    });
  });

  group('mapToFailure · every key of the labeling RPCs (F-02)', () {
    Failure rpc(String key) =>
        mapToFailure(PostgrestException(message: key, code: 'P0001'));

    for (final key in [
      'fraud_type_required',
      'severity_required',
      'severity_not_allowed',
      'justification_required',
      'final_type_must_differ',
      'invalid_action',
    ]) {
      test('$key is a validation failure with its key', () {
        expect(rpc(key), Failure.validation(key: key));
      });
    }

    for (final key in ['transaction_not_found', 'alert_not_found']) {
      test('$key is notFound', () {
        expect(rpc(key), const Failure.notFound());
      });
    }

    test('alert_already_resolved is a conflict with its key', () {
      expect(
        rpc('alert_already_resolved'),
        const Failure.conflict(key: 'alert_already_resolved'),
      );
    });
  });

  group('mapToFailure · every Postgres and PostgREST code', () {
    Failure code(String code) =>
        mapToFailure(PostgrestException(message: 'detail', code: code));

    test('P0002 (no_data_found) is notFound', () {
      expect(code('P0002'), const Failure.notFound());
    });

    test('PGRST116 (single found no row) is notFound', () {
      expect(code('PGRST116'), const Failure.notFound());
    });

    test('PGRST301 and PGRST303 (bad JWT) are unauthorized', () {
      expect(code('PGRST301'), const Failure.unauthorized());
      expect(code('PGRST303'), const Failure.unauthorized());
    });

    test('42501 (RLS or grant) is forbidden', () {
      expect(code('42501'), const Failure.forbidden());
    });

    test('23505 (unique violation) is a conflict', () {
      expect(code('23505'), const Failure.conflict(key: 'detail'));
    });

    test('23514, 23502 and 23503 (CHECK, NOT NULL, FK) are validation', () {
      for (final c in ['23514', '23502', '23503']) {
        expect(code(c), const Failure.validation(key: 'detail'));
      }
    });

    test('any other code is unknown, keeping the code for the logs', () {
      expect(code('XX000'), const Failure.unknown(message: '[XX000] detail'));
    });
  });
}
