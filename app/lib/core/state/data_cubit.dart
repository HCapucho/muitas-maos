import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../errors/app_exception.dart';
import 'load_status.dart';

export 'load_status.dart';

class DataState<T> extends Equatable {
  const DataState({
    this.status = LoadStatus.loading,
    this.data,
    this.errorMessage,
  });

  final LoadStatus status;
  final T? data;
  final String? errorMessage;

  bool get isLoaded => status == LoadStatus.success;

  @override
  List<Object?> get props => [status, data, errorMessage];
}

/// Loads one piece of data for a page and reloads it after changes.
class DataCubit<T> extends Cubit<DataState<T>> {
  DataCubit(this._loader) : super(DataState<T>());

  final Future<T> Function() _loader;

  /// [quiet] keeps the current data on screen while reloading
  /// (after a change), instead of showing the loading skeleton.
  Future<void> load({bool quiet = false}) async {
    if (!quiet || !state.isLoaded) emit(DataState<T>());
    try {
      final data = await _loader();
      if (!isClosed) emit(DataState<T>(status: LoadStatus.success, data: data));
    } on AppException catch (error) {
      if (isClosed) return;
      // A failed quiet reload keeps what was on screen.
      if (quiet && state.isLoaded) return;
      emit(
        DataState<T>(status: LoadStatus.failure, errorMessage: error.message),
      );
    }
  }
}
