import 'parallel_model.dart';
import 'parallel_result.dart';

/// Runs several API calls at once and hands back every result, like the
/// original app's ParallelService (now without polling).
class ParallelService {
  // ignore: prefer_initializing_formals
  ParallelService({required List<ParallelModel> services}) : _services = services;

  final List<ParallelModel> _services;
  final List<ParallelResult> _results = [];

  /// [minDuration] keeps a loading state on screen long enough to be seen.
  Future<List<ParallelResult>> getResults({Duration minDuration = Duration.zero}) async {
    final all = Future.wait(_services.map((s) async =>
        ParallelResult(name: s.name, finalResult: await s.service)));
    final out = await Future.wait([all, Future.delayed(minDuration)]);
    _results
      ..clear()
      ..addAll(out.first as List<ParallelResult>);
    return _results;
  }

  bool isServicesFailed() => _results.any((e) => e.finalResult.hasError);

  ParallelResult firstError() => _results.firstWhere((e) => e.finalResult.hasError);

  dynamic dataOf(String name) =>
      _results.firstWhere((e) => e.name == name).finalResult.responseData?.data;
}
