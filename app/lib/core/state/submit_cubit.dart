import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../errors/app_exception.dart';
import 'submit_status.dart';

class SubmitState extends Equatable {
  const SubmitState({this.status = SubmitStatus.idle, this.errorMessage});

  final SubmitStatus status;
  final String? errorMessage;

  bool get isSubmitting => status == SubmitStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage];
}

/// Runs one save action of a form or sheet and tells the page how it went.
/// The page decides what to save; this only tracks sending and errors.
class SubmitCubit extends Cubit<SubmitState> {
  SubmitCubit() : super(const SubmitState());

  /// Returns true when the action worked. Ignores taps while sending.
  Future<bool> run(Future<void> Function() action) async {
    if (state.isSubmitting) return false;
    emit(const SubmitState(status: SubmitStatus.submitting));
    try {
      await action();
      emit(const SubmitState(status: SubmitStatus.success));
      return true;
    } on AppException catch (error) {
      emit(
        SubmitState(status: SubmitStatus.failure, errorMessage: error.message),
      );
      return false;
    }
  }
}
