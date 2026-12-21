import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/app_links.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/state/submit_status.dart';
import '../data/invites_repository.dart';

part 'invite_state.dart';

/// Creates the invite link to share with someone who will take care together.
class InviteCubit extends Cubit<InviteState> {
  InviteCubit(this._repository) : super(const InviteState());

  final InvitesRepository _repository;

  Future<void> create(String careRecipientId) async {
    emit(const InviteState(status: SubmitStatus.submitting));
    try {
      final code = await _repository.create(careRecipientId);
      emit(
        InviteState(
          status: SubmitStatus.success,
          link: '${AppLinks.origin}/convite/$code',
        ),
      );
    } on AppException catch (error) {
      emit(
        InviteState(status: SubmitStatus.failure, errorMessage: error.message),
      );
    }
  }
}
