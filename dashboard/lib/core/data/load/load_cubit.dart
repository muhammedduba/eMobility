import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/kit.dart';
import '../network/result/result.dart';
import '../network/services/parallel/parallel_model.dart';
import '../network/services/parallel/parallel_service.dart';

/// State of a page that loads one or more named calls at once.
class LoadState {
  const LoadState({this.data = const {}, this.error, this.loading = true, this.busy = false});

  /// Result of each call, by the name it was loaded under.
  final Map<String, dynamic> data;
  final String? error;
  final bool loading;

  /// An action is running (a save, a command).
  final bool busy;

  bool get ready => !loading && error == null;

  LoadState copyWith({Map<String, dynamic>? data, String? error, bool? loading, bool? busy, bool clearError = false}) =>
      LoadState(
        data: data ?? this.data,
        error: clearError ? null : (error ?? this.error),
        loading: loading ?? this.loading,
        busy: busy ?? this.busy,
      );
}

/// The dashboard's page cubits: they name their calls, run them together
/// through [ParallelService] like the app does, and keep the results.
abstract class LoadCubit extends Cubit<LoadState> {
  LoadCubit() : super(const LoadState());

  /// The calls this page needs, by name.
  Map<String, Future<FinalResult> Function()> get calls;

  T? of<T>(String name) => state.data[name] as T?;
  List<Map<String, dynamic>> listOf(String name) =>
      ((state.data[name] as List?) ?? const []).cast<Map<String, dynamic>>();

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(loading: true, clearError: true));
    final p = ParallelService(services: [
      for (final e in calls.entries) ParallelModel(service: e.value(), name: e.key),
    ]);
    await p.getResults(minDuration: silent ? Duration.zero : const Duration(milliseconds: 350));
    if (isClosed) return;
    if (p.isServicesFailed()) {
      if (silent) return;
      emit(state.copyWith(loading: false, error: p.firstError().finalResult.error!.msg));
      return;
    }
    emit(LoadState(data: {for (final k in calls.keys) k: p.dataOf(k)}, loading: false));
  }

  /// Runs an action, shows its error as a toast, reloads quietly on success.
  Future<dynamic> act(BuildContext context, Future<FinalResult> call, {String? done, bool reload = true}) async {
    emit(state.copyWith(busy: true));
    final r = await call;
    if (isClosed) return null;
    emit(state.copyWith(busy: false));
    if (r.hasError) {
      if (context.mounted) showMessage(context, message: r.error!.msg, isError: true);
      return null;
    }
    if (done != null && context.mounted) showMessage(context, message: done);
    if (reload) await load(silent: true);
    return r.responseData?.data ?? true;
  }
}

/// Builds the loading, error and ready states of a [LoadCubit] page.
class LoadBuilder<C extends LoadCubit> extends StatelessWidget {
  const LoadBuilder({super.key, required this.builder});
  final Widget Function(BuildContext context, C cubit, LoadState state) builder;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<C, LoadState>(builder: (context, state) {
      final c = context.read<C>();
      final Widget child;
      if (state.loading && state.data.isEmpty) {
        child = const Center(key: ValueKey('loading'), child: HexSpinner(size: 48));
      } else if (state.error != null && state.data.isEmpty) {
        child = Center(
          key: const ValueKey('error'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: MessageView(
              icon: Icons.cloud_off_rounded,
              title: state.error!,
              actionLabel: 'try_again'.tr(),
              onAction: c.load,
            ),
          ),
        );
      } else {
        child = KeyedSubtree(key: const ValueKey('ready'), child: builder(context, c, state));
      }
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutCubic,
        child: child,
      );
    });
  }
}
