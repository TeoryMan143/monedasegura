import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/catalogs/catalog_providers.dart';
import '../../../../core/domain/page_result.dart';
import '../../../../core/realtime/realtime_service.dart';
import '../../data/transactions_repository.dart';
import '../../domain/transaction_row.dart';
import '../../domain/transactions_query.dart';

/// A failed page shows «Reintentar» at once instead of a long skeleton.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Reloads the provider of [ref] when Realtime says that labels changed, for example
/// because another analyst labeled (HU-16). The query does not change, so the page,
/// the filters, the sort and the selection stay; the table keeps its rows while the new
/// ones load. Features never open channels: they only listen to the service.
void _reloadOnLabelChanges(Ref ref) {
  final realtime = ref.watch(realtimeServiceProvider);
  final changes = realtime.labelsChanged.listen((_) => ref.invalidateSelf());
  // After a reconnect: the changes made while the channel was down never arrive.
  final resync = realtime.resynced.listen((_) => ref.invalidateSelf());
  ref.onDispose(() {
    changes.cancel();
    resync.cancel();
  });
}

/// The page of the A-01 list for a query (HU-02), reloaded on Realtime label changes. Waits for the `countries` catalog,
/// which gives each row its country (kept alive, so it loads once per session).
final transactionsPageProvider = FutureProvider.autoDispose
    .family<PageResult<TransactionRow>, TransactionsQuery>(
      (ref, query) async {
        _reloadOnLabelChanges(ref);
        final repository = ref.watch(transactionsRepositoryProvider);
        final countries = await ref.watch(countriesProvider.future);
        return repository.fetchPage(query, countries: countries);
      },
      retry: _noAutoRetry,
      name: 'transactionsPageProvider',
    );

/// Unlabeled transactions that match the filters, for «3.906 sin etiquetar» (HU-02).
///
/// Watch it with [TransactionsQuery.filtersOnly]: page and sort do not change the count,
/// so moving between pages does not ask for it again.
final transactionsUnlabeledCountProvider = FutureProvider.autoDispose
    .family<int, TransactionsQuery>(
      (ref, query) async {
        _reloadOnLabelChanges(ref);
        final repository = ref.watch(transactionsRepositoryProvider);
        final countries = await ref.watch(countriesProvider.future);
        return repository.countUnlabeled(query, countries: countries);
      },
      retry: _noAutoRetry,
      name: 'transactionsUnlabeledCountProvider',
    );
