import 'package:flutter_test/flutter_test.dart';
import 'package:muitas_maos/core/state/submit_status.dart';
import 'package:muitas_maos/features/auth/cubit/auth_form_cubit.dart';

import '../../fakes.dart';

void main() {
  test('sign in: submitting, then success', () async {
    final cubit = AuthFormCubit(FakeAuthRepository());
    final states = <AuthFormState>[];
    final subscription = cubit.stream.listen(states.add);

    await cubit.signIn(email: 'ana@exemplo.com', password: '12345678');
    await Future<void>.delayed(Duration.zero); // let the last state arrive
    await subscription.cancel();

    expect(states.map((s) => s.status), [
      SubmitStatus.submitting,
      SubmitStatus.success,
    ]);
  });

  test('sign in: shows the repository message on failure', () async {
    final repository = FakeAuthRepository()
      ..failWith = 'E-mail ou senha incorretos.';
    final cubit = AuthFormCubit(repository);

    await cubit.signIn(email: 'ana@exemplo.com', password: 'errada');

    expect(
      cubit.state,
      const AuthFormState(
        status: SubmitStatus.failure,
        errorMessage: 'E-mail ou senha incorretos.',
      ),
    );
  });

  test('sign up: tells when the e-mail must be confirmed first', () async {
    final repository = FakeAuthRepository()..signUpNeedsConfirmation = true;
    final cubit = AuthFormCubit(repository);

    await cubit.signUp(
      name: 'Ana',
      email: 'ana@exemplo.com',
      password: '12345678',
    );

    expect(cubit.state.status, SubmitStatus.success);
    expect(cubit.state.needsEmailConfirmation, isTrue);
  });
}
