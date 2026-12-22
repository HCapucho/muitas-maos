import 'package:flutter_test/flutter_test.dart';
import 'package:muitas_maos/app/router.dart';
import 'package:muitas_maos/features/auth/cubit/auth_cubit.dart';
import 'package:muitas_maos/features/auth/pages/email_link_page.dart';

void main() {
  String? redirect(AuthStatus status, String location) =>
      authRedirect(status, Uri.parse(location));

  group('not logged in', () {
    test('goes to login, remembering the page', () {
      expect(redirect(AuthStatus.unauthenticated, '/'), '/entrar');
      expect(
        redirect(AuthStatus.unauthenticated, '/convite/abc'),
        '/entrar?de=%2Fconvite%2Fabc',
      );
    });

    test('can open the public pages', () {
      expect(redirect(AuthStatus.unauthenticated, '/entrar'), isNull);
      expect(redirect(AuthStatus.unauthenticated, '/criar-conta'), isNull);
      expect(redirect(AuthStatus.unauthenticated, '/esqueci-a-senha'), isNull);
    });
  });

  group('logged in', () {
    test('leaves the login page to where it came from', () {
      expect(redirect(AuthStatus.authenticated, '/entrar'), '/');
      expect(
        redirect(AuthStatus.authenticated, '/entrar?de=%2Fconvite%2Fabc'),
        '/convite/abc',
      );
    });

    test('ignores unsafe return addresses', () {
      expect(
        redirect(AuthStatus.authenticated, '/entrar?de=%2F%2Fexemplo.com'),
        '/',
      );
      expect(
        redirect(
          AuthStatus.authenticated,
          '/entrar?de=https%3A%2F%2Fexemplo.com',
        ),
        '/',
      );
    });

    test('keeps app pages', () {
      expect(redirect(AuthStatus.authenticated, '/pessoas/1'), isNull);
    });
  });

  test('e-mail links open logged in or not', () {
    const link = '/confirmar?token_hash=abc&type=email';
    expect(redirect(AuthStatus.unauthenticated, link), isNull);
    expect(redirect(AuthStatus.authenticated, link), isNull);
    expect(redirect(AuthStatus.passwordRecovery, link), '/nova-senha');
  });

  test('after an e-mail link, only opens pages of the app', () {
    expect(emailLinkDestination('https://x.dev/convite/abc'), '/convite/abc');
    expect(emailLinkDestination('https://evil.com/roubo'), '/roubo');
    expect(emailLinkDestination('https://x.dev//evil.com'), '/');
    expect(emailLinkDestination('br.com.muitasmaos.app://login-callback'), '/');
    expect(emailLinkDestination('https://x.dev/nova-senha'), '/');
    expect(emailLinkDestination(null), '/');
  });

  test('password recovery always goes to the new password page', () {
    expect(redirect(AuthStatus.passwordRecovery, '/'), '/nova-senha');
    expect(redirect(AuthStatus.passwordRecovery, '/nova-senha'), isNull);
  });
}
