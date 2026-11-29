import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/alert_status.dart';
import '../../../../core/domain/fraud_type.dart';
import '../../domain/alerts_query.dart';

final alertsQueryProvider = NotifierProvider<AlertsQueryNotifier, AlertsQuery>(
  AlertsQueryNotifier.new,
  name: 'alertsQueryProvider',
);

class AlertsQueryNotifier extends Notifier<AlertsQuery> {
  @override
  AlertsQuery build() => const AlertsQuery();

  void setMinScore(int? minScore) =>
      state = state.copyWith(minScore: minScore, page: 1);

  void setSuggestedType(FraudType? type) =>
      state = state.copyWith(suggestedType: type, page: 1);

  void setStatus(AlertStatus status) =>
      state = state.copyWith(status: status, page: 1);

  void setPageSize(int pageSize) {
    assert(AlertsQuery.pageSizes.contains(pageSize), 'Unsupported $pageSize');
    state = state.copyWith(pageSize: pageSize, page: 1);
  }

  void setPage(int page) {
    if (page < 1) return;
    state = state.copyWith(page: page);
  }

  /// Goes back to the last page that exists for [total] alerts, when the current one is
  /// past it: another analyst resolved the alerts it showed (HU-06, HU-16).
  void leavePageIfPastEnd(int total) {
    final lastPage = total == 0 ? 1 : (total / state.pageSize).ceil();
    if (state.page > lastPage) state = state.copyWith(page: lastPage);
  }

  void reset() => state = const AlertsQuery();
}
