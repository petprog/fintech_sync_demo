import '../../core/utils/isolate_parser.dart';

/// Use case: Compute wallet balance from transaction history.
///
/// [Interview note — Performance]:
/// This intentionally supports running on either the main isolate
/// or a background isolate, controlled by a Settings toggle.
/// This lets us demonstrate the performance difference in DevTools:
/// - Main isolate: balance computation blocks the UI thread,
///   causing visible jank on the transaction list.
/// - Background isolate: computation runs in parallel, UI stays smooth,
///   but there's ~3ms overhead from isolate spawn + data serialization.
class ComputeBalanceUseCase {
  /// Compute the total balance from a list of transaction maps.
  ///
  /// [useIsolate]: When true, computation runs on a background isolate.
  Future<double> call(
    List<Map<String, dynamic>> transactions, {
    bool useIsolate = true,
  }) {
    return IsolateParser.computeBalance(
      transactions,
      useIsolate: useIsolate,
    );
  }
}
