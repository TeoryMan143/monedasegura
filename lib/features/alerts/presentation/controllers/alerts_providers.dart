import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/page_result.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/realtime/realtime_service.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../../../auth/presentation/controllers/session_controller.dart';
import '../../../customer/presentation/controllers/customer_view_controller.dart';
import '../../data/alerts_repository.dart';
import '../../domain/ai_alert.dart';
import '../../domain/alert_detail.dart';
import '../../domain/alerts_query.dart';
import '../../domain/resolve_alert_input.dart';

/// A failed request shows «Reintentar» at once instead of a long skeleton.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// The alerts repository of the app (HU-06, HU-07, HU-08).
final alertsRepositoryProvider = Provider<AlertsRepository>(
  (ref) => AlertsRepository(ref.watch(supabaseClientProvider)),
  name: 'alertsRepositoryProvider',
);

/// Reloads the provider of [ref] when Realtime says that alerts changed: a new alert
/// from the AI, or one that another analyst resolved (HU-16). With [onlyAlertId], only
/// when that alert is among them. Always after a reconnect, since what changed while the
/// channel was down is unknown. Features never open channels: they only listen to the
/// service.
void _reloadOnAlertChanges(Ref ref, {String? onlyAlertId}) {
  final realtime = ref.watch(realtimeServiceProvider);
  final changes = realtime.alertsChanged.listen((ids) {
    if (onlyAlertId == null || ids.contains(onlyAlertId)) ref.invalidateSelf();
  });
  final resync = realtime.resynced.listen((_) => ref.invalidateSelf());
  ref.onDispose(() {
    changes.cancel();
    resync.cancel();
  });
}

/// One page of the inbox for [AlertsQuery] (HU-06), reloaded on Realtime alert changes.
/// The screen watches `alertsQueryProvider` and passes its value here, so a reload keeps
/// the page, the filters and the sort.
final alertsPageProvider = FutureProvider.autoDispose
    .family<PageResult<AiAlert>, AlertsQuery>(
      (ref, query) {
        _reloadOnAlertChanges(ref);
        return ref.watch(alertsRepositoryProvider).list(query);
      },
      retry: _noAutoRetry,
      name: 'alertsPageProvider',
    );

/// The alert with its reasons and transactions, by alert ID (HU-07). Reloaded when
/// Realtime reports a change of this alert, so A-05 shows that someone else resolved it.
final alertDetailProvider = FutureProvider.autoDispose
    .family<AlertDetail, String>(
      (ref, alertId) {
        _reloadOnAlertChanges(ref, onlyAlertId: alertId);
        return ref.watch(alertsRepositoryProvider).getById(alertId);
      },
      retry: _noAutoRetry,
      name: 'alertDetailProvider',
    );

/// Resolves an alert as the signed-in analyst (HU-08) and reloads the inbox and the
/// detail, so they show the new status.
///
/// Throws the [Failure] of the repository: `conflict` when someone resolved it first,
/// `validation` with the key of the broken rule.
final resolveAlertProvider =
    Provider<Future<void> Function(ResolveAlertInput input)>((ref) {
      return (input) async {
        if (ref.read(sessionProvider) == null) {
          throw const Failure.unauthorized();
        }
        await ref.read(alertsRepositoryProvider).resolve(input);
        ref
          ..invalidate(alertsPageProvider)
          // The side menu counter drops at once, without waiting for Realtime.
          ..invalidate(pendingAlertsCountProvider)
          // A-02 shows how many alerts of the customer are still pending.
          ..invalidate(customerViewProvider);
        ref.invalidate(alertDetailProvider(input.alertId));
      };
    }, name: 'resolveAlertProvider');

/// Pending alerts for the counter next to «Alertas IA» in the side menu (HU-06, HU-16).
///
/// Reloads when Realtime reports alert changes: a new alert from the AI, or one that
/// another analyst resolved. The feature only listens to the realtime service.
final pendingAlertsCountProvider = FutureProvider.autoDispose<int>((ref) {
  _reloadOnAlertChanges(ref);
  return ref.watch(alertsRepositoryProvider).countPending();
}, name: 'pendingAlertsCountProvider');
