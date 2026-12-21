import '../../../core/state/data_cubit.dart';
import '../data/medication.dart';
import '../data/medications_repository.dart';

export '../../../core/state/data_cubit.dart';

/// Medications and pillbox of one person, shared by the person pages.
class MedicationsCubit extends DataCubit<MedicationsSnapshot> {
  MedicationsCubit(MedicationsRepository repository, String careRecipientId)
    : super(() => repository.fetchAll(careRecipientId));
}
