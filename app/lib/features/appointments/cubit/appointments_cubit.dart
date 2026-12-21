import '../../../core/state/data_cubit.dart';
import '../data/appointment.dart';
import '../data/appointments_repository.dart';

export '../../../core/state/data_cubit.dart';

/// Appointments and exams of one person, shared by the person pages.
class AppointmentsCubit extends DataCubit<List<Appointment>> {
  AppointmentsCubit(AppointmentsRepository repository, String careRecipientId)
    : super(() => repository.fetchAll(careRecipientId));
}
