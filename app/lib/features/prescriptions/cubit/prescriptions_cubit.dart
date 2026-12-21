import '../../../core/state/data_cubit.dart';
import '../data/prescription.dart';
import '../data/prescriptions_repository.dart';

export '../../../core/state/data_cubit.dart';

/// Prescriptions of one person, shared by the person pages.
class PrescriptionsCubit extends DataCubit<List<Prescription>> {
  PrescriptionsCubit(PrescriptionsRepository repository, String careRecipientId)
    : super(() => repository.fetchAll(careRecipientId));
}
