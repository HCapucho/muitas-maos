import '../../../core/state/data_cubit.dart';
import '../data/care_action.dart';
import '../data/history_repository.dart';

export '../../../core/state/data_cubit.dart';

class HistoryCubit extends DataCubit<List<CareAction>> {
  HistoryCubit(
    HistoryRepository repository,
    String careRecipientId, {
    String? medicationId,
    int limit = 100,
  }) : super(
         () => repository.fetch(
           careRecipientId,
           medicationId: medicationId,
           limit: limit,
         ),
       );
}
