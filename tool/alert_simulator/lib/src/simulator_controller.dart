import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'simulated_alert.dart';
import 'simulator_client.dart';
import 'simulator_config.dart';

/// The project and key. `main` overrides it with the environment variables.
final simulatorConfigProvider = Provider<SimulatorConfig>(
  (ref) => throw UnimplementedError('Override simulatorConfigProvider in main'),
  name: 'simulatorConfigProvider',
);

final simulatorClientProvider = Provider<SimulatorClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return SimulatorClient(ref.watch(simulatorConfigProvider), client);
}, name: 'simulatorClientProvider');

/// Intervals offered for the automatic mode.
const autoIntervals = [
  Duration(minutes: 1),
  Duration(minutes: 2),
  Duration(minutes: 5),
];

/// What the simulator has done in this session.
class SimulatorState {
  const SimulatorState({
    this.alerts = const [],
    this.busy = false,
    this.interval = const Duration(minutes: 2),
    this.nextAt,
    this.failure,
  });

  /// Alerts raised in this session, newest first.
  final List<SimulatedAlert> alerts;

  /// A call is on its way.
  final bool busy;

  /// How often the automatic mode raises one.
  final Duration interval;

  /// When the automatic mode raises the next one. Null while it is off.
  final DateTime? nextAt;

  /// Why the last call failed. The automatic mode stops on a failure.
  final SimulatorFailure? failure;

  bool get auto => nextAt != null;

  SimulatorState copyWith({
    List<SimulatedAlert>? alerts,
    bool? busy,
    Duration? interval,
    DateTime? Function()? nextAt,
    SimulatorFailure? Function()? failure,
  }) => SimulatorState(
    alerts: alerts ?? this.alerts,
    busy: busy ?? this.busy,
    interval: interval ?? this.interval,
    nextAt: nextAt == null ? this.nextAt : nextAt(),
    failure: failure == null ? this.failure : failure(),
  );
}

/// Kept alive: the automatic mode runs while the window is open.
final simulatorProvider = NotifierProvider<SimulatorController, SimulatorState>(
  SimulatorController.new,
  name: 'simulatorProvider',
);

class SimulatorController extends Notifier<SimulatorState> {
  /// The list keeps the last ones only: it is a log, not a report.
  static const maxShown = 50;

  Timer? _timer;

  @override
  SimulatorState build() {
    ref.onDispose(() => _timer?.cancel());
    return const SimulatorState();
  }

  /// Raises [count] alerts one after another. Stops at the first failure.
  Future<void> generate({int count = 1}) async {
    if (state.busy) return;
    state = state.copyWith(busy: true, failure: () => null);
    final client = ref.read(simulatorClientProvider);
    try {
      for (var i = 0; i < count; i++) {
        final alert = await client.simulate();
        if (!ref.mounted) return;
        state = state.copyWith(
          alerts: [alert, ...state.alerts].take(maxShown).toList(),
        );
      }
    } on Object catch (error) {
      // Any error, not only the expected ones, shows in the banner and stops the auto mode.
      if (!ref.mounted) return;
      _timer?.cancel();
      final failure = error is SimulatorFailure
          ? error
          : SimulatorFailure(SimulatorFailureKind.unknown, detail: '$error');
      // Also in the console of `flutter run`, to copy it from there.
      debugPrint(
        'simulate_ai_alert failed · ${failure.kind.name}: ${failure.detail}',
      );
      state = state.copyWith(failure: () => failure, nextAt: () => null);
    } finally {
      if (ref.mounted) state = state.copyWith(busy: false);
    }
  }

  /// Changes how often the automatic mode raises one, restarting it if it is on.
  void setInterval(Duration interval) {
    state = state.copyWith(interval: interval);
    if (state.auto) _schedule();
  }

  /// Raises one now and then one every [SimulatorState.interval].
  Future<void> startAuto() async {
    _schedule();
    await generate();
  }

  void stopAuto() {
    _timer?.cancel();
    state = state.copyWith(nextAt: () => null);
  }

  void dismissFailure() => state = state.copyWith(failure: () => null);

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(state.interval, (_) {
      state = state.copyWith(nextAt: () => DateTime.now().add(state.interval));
      unawaited(generate());
    });
    state = state.copyWith(nextAt: () => DateTime.now().add(state.interval));
  }
}
