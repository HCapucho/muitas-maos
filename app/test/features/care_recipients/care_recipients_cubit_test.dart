import 'package:flutter_test/flutter_test.dart';
import 'package:muitas_maos/features/care_recipients/cubit/care_recipients_cubit.dart';
import 'package:muitas_maos/features/care_recipients/data/care_recipient.dart';

import '../../fakes.dart';

void main() {
  const maria = CareRecipient(id: '1', name: 'Dona Maria', isAdmin: true);

  test('loads the list', () async {
    final cubit = CareRecipientsCubit(
      FakeCareRecipientsRepository(items: [maria]),
    );

    await cubit.load();

    expect(
      cubit.state,
      const CareRecipientsState(status: LoadStatus.success, items: [maria]),
    );
  });

  test('shows the message when loading fails', () async {
    final repository = FakeCareRecipientsRepository()
      ..failWith = 'Sem conexão.';
    final cubit = CareRecipientsCubit(repository);

    await cubit.load();

    expect(cubit.state.status, LoadStatus.failure);
    expect(cubit.state.errorMessage, 'Sem conexão.');
  });
}
