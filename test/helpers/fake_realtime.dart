import 'package:flutter_test/flutter_test.dart';
import 'package:monedasegura/core/realtime/fake_realtime_service.dart';

/// A realtime service without channels for a test, closed when the test ends.
///
/// Override `realtimeServiceProvider` with it wherever a provider listens to Realtime
/// (the A-01 and A-02 pages and progress), and push changes with
/// `simulateLabelChange` as another analyst would.
FakeRealtimeService fakeRealtime() {
  final service = FakeRealtimeService();
  addTearDown(service.dispose);
  return service;
}
