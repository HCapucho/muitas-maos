import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/state/submit_status.dart';
import '../data/care_recipients_repository.dart';

part 'create_care_recipient_state.dart';

class CreateCareRecipientCubit extends Cubit<CreateCareRecipientState> {
  CreateCareRecipientCubit(this._repository)
    : super(const CreateCareRecipientState());

  final CareRecipientsRepository _repository;

  Future<void> create({required String name, String? notes}) async {
    emit(const CreateCareRecipientState(status: SubmitStatus.submitting));
    try {
      final id = await _repository.create(name: name, notes: notes);
      emit(
        CreateCareRecipientState(status: SubmitStatus.success, createdId: id),
      );
    } on AppException catch (error) {
      emit(
        CreateCareRecipientState(
          status: SubmitStatus.failure,
          errorMessage: error.message,
        ),
      );
    }
  }
}
