import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../audit/presentation/controllers/label_history_controller.dart';
import '../../../customer/presentation/controllers/customer_report_controller.dart';
import '../../../customer/presentation/controllers/customer_view_controller.dart';
import '../../../statistics/presentation/controllers/statistics_providers.dart';
import '../../../transactions/presentation/controllers/transactions_page_controller.dart';

/// After saving labels (HU-04, HU-05) or resolving an alert (HU-08), every read that
/// shows them asks the database again: the A-01 table and its unlabeled count, the A-02
/// table and progress of any customer, the report history, N-03 and the statistics
/// (HU-13). Whole families, because one save can touch transactions of several customers.
void invalidateLabelReads(Ref ref) {
  ref
    ..invalidate(transactionsPageProvider)
    ..invalidate(transactionsUnlabeledCountProvider)
    ..invalidate(customerTransactionsPageProvider)
    ..invalidate(customerLabelProgressProvider)
    ..invalidate(customerHistoryProvider)
    ..invalidate(labelHistoryProvider);
  invalidateStatistics(ref);
}
