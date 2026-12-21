import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../appointments/cubit/appointments_cubit.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../medications/cubit/medications_cubit.dart';
import '../../prescriptions/cubit/prescriptions_cubit.dart';
import '../cubit/care_recipient_cubit.dart';
import '../data/care_recipient.dart';

/// Data of one person shared by all the pages under /pessoas/:id.
/// Each part loads the first time a page asks for it.
class CareRecipientScope extends StatelessWidget {
  const CareRecipientScope({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => CareRecipientCubit(context.read(), id)..load(),
        ),
        BlocProvider(
          create: (context) => MedicationsCubit(context.read(), id)..load(),
        ),
        BlocProvider(
          create: (context) => AppointmentsCubit(context.read(), id)..load(),
        ),
        BlocProvider(
          create: (context) => PrescriptionsCubit(context.read(), id)..load(),
        ),
      ],
      child: child,
    );
  }
}

/// Names of the people around the person, for "who did it" texts.
class CareCircle {
  const CareCircle({
    required this.careRecipient,
    required this.caregivers,
    required this.myId,
  });

  /// Reads the circle and rebuilds the widget when it changes.
  factory CareCircle.of(BuildContext context) {
    final state = context.watch<CareRecipientCubit>().state;
    final myId = context.select((AuthCubit cubit) => cubit.state.user?.id);
    return CareCircle(
      careRecipient: state.careRecipient,
      caregivers: state.caregivers,
      myId: myId,
    );
  }

  final CareRecipient? careRecipient;
  final List<Caregiver> caregivers;
  final String? myId;

  String get personName => careRecipient?.name ?? '';

  /// "Você", the caregiver name, or "Alguém" for who left.
  String nameOf(String? userId) {
    if (userId == null) return 'Alguém';
    if (userId == myId) return 'Você';
    for (final caregiver in caregivers) {
      if (caregiver.userId == userId) return caregiver.name;
    }
    return 'Alguém';
  }

  /// Same color the person has in the "Quem cuida" list.
  int indexOf(String? userId) =>
      caregivers.indexWhere((caregiver) => caregiver.userId == userId);
}

extension CareRecipientPaths on BuildContext {
  /// Path of the person whose pages are open, e.g. "/pessoas/abc".
  String get personPath =>
      '/pessoas/${read<CareRecipientCubit>().careRecipientId}';
}
