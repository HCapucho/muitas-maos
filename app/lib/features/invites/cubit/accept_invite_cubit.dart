import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/state/submit_status.dart';
import '../data/invites_repository.dart';

part 'accept_invite_state.dart';

class AcceptInviteCubit extends Cubit<AcceptInviteState> {
  AcceptInviteCubit(this._repository) : super(const AcceptInviteState());

  final InvitesRepository _repository;

  Future<void> accept(String code) async {
    emit(const AcceptInviteState());
    try {
      final careRecipientId = await _repository.accept(code);
      emit(
        AcceptInviteState(
          status: SubmitStatus.success,
          careRecipientId: careRecipientId,
        ),
      );
    } on AppException catch (error) {
      emit(
        AcceptInviteState(
          status: SubmitStatus.failure,
          errorMessage: error.message,
        ),
      );
    }
  }
}
