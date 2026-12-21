import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../data/medication.dart';
import '../data/medications_repository.dart';

sealed class CmedSearchEvent {
  const CmedSearchEvent();
}

/// The text in the search field changed.
final class CmedQueryChanged extends CmedSearchEvent {
  const CmedQueryChanged(this.query);

  final String query;
}

enum CmedSearchStatus { idle, searching, done, failure }

class CmedSearchState extends Equatable {
  const CmedSearchState({
    this.status = CmedSearchStatus.idle,
    this.query = '',
    this.results = const [],
    this.errorMessage,
  });

  final CmedSearchStatus status;
  final String query;
  final List<CmedProduct> results;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, query, results, errorMessage];
}

/// Searches the ANVISA table while the user types. Waits for a short pause
/// in typing and ignores answers to old searches.
class CmedSearchBloc extends Bloc<CmedSearchEvent, CmedSearchState> {
  CmedSearchBloc(
    this._repository, {
    this.pause = const Duration(milliseconds: 350),
  }) : super(const CmedSearchState()) {
    on<CmedQueryChanged>(_onQueryChanged);
  }

  final MedicationsRepository _repository;
  final Duration pause;
  String _latest = '';

  Future<void> _onQueryChanged(
    CmedQueryChanged event,
    Emitter<CmedSearchState> emit,
  ) async {
    final query = event.query.trim();
    _latest = query;
    if (query.length < 3) {
      emit(CmedSearchState(query: query));
      return;
    }
    emit(
      CmedSearchState(
        status: CmedSearchStatus.searching,
        query: query,
        results: state.results,
      ),
    );
    await Future<void>.delayed(pause);
    if (query != _latest) return;
    try {
      final results = await _repository.searchCmed(query);
      if (query != _latest) return;
      emit(
        CmedSearchState(
          status: CmedSearchStatus.done,
          query: query,
          results: results,
        ),
      );
    } on AppException catch (error) {
      if (query != _latest) return;
      emit(
        CmedSearchState(
          status: CmedSearchStatus.failure,
          query: query,
          errorMessage: error.message,
        ),
      );
    }
  }
}
