// Gera os e-mails do login em ../supabase/templates a partir de um layout só.
// Rodar depois de mudar um texto: fvm dart run tool/build_emails.dart
// Publicar: ver "E-mails" no README.
//
// Os {{ ... }} são preenchidos pelo Supabase. Nada digitado por quem se cadastra
// (como o nome) entra aqui: alguém poderia usar isso para mandar recado a terceiros.
import 'dart:io';

const _teal = '#185F62';
const _orange = '#C4622A';
const _cream = '#FBF5E8';
const _ink = '#22302F';
const _inkSoft = '#5E6B69';
const _line = '#E8DAC2';
const _font = "Nunito, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif";

String _link(String type) =>
    '{{ .SiteURL }}/confirmar?token_hash={{ .TokenHash }}&amp;type=$type'
    '&amp;voltar={{ .RedirectTo }}';

class _Email {
  const _Email({
    required this.file,
    required this.preview,
    required this.title,
    required this.paragraphs,
    this.button,
    this.linkType,
    this.code = false,
    required this.note,
  });

  final String file;

  /// Text shown beside the subject in the inbox.
  final String preview;
  final String title;
  final List<String> paragraphs;
  final String? button;
  final String? linkType;
  final bool code;
  final String note;
}

const _ignore =
    'Não foi você? Pode ignorar este e-mail: nada muda na sua conta.';

const _emails = [
  _Email(
    file: 'confirmation',
    preview: 'Falta só confirmar que este e-mail é seu.',
    title: 'Confirme seu e-mail',
    paragraphs: [
      'Boas-vindas ao Muitas Mãos! Confirme que este e-mail é seu para começar '
          'a organizar remédios, receitas, consultas e exames junto com a '
          'família.',
    ],
    button: 'Confirmar e-mail',
    linkType: 'email',
    note:
        'O link vale por 1 hora. Se você não criou esta conta, pode ignorar '
        'este e-mail.',
  ),
  _Email(
    file: 'recovery',
    preview: 'Toque no botão para escolher uma senha nova.',
    title: 'Crie uma nova senha',
    paragraphs: [
      'Recebemos um pedido para trocar a senha da sua conta. Toque no botão '
          'para escolher uma nova.',
    ],
    button: 'Criar nova senha',
    linkType: 'recovery',
    note: 'O link vale por 1 hora e só funciona uma vez. $_ignore',
  ),
  _Email(
    file: 'magic_link',
    preview: 'Entre no Muitas Mãos sem digitar a senha.',
    title: 'Seu link para entrar',
    paragraphs: ['Toque no botão para entrar na sua conta, sem senha.'],
    button: 'Entrar no Muitas Mãos',
    linkType: 'email',
    note: 'O link vale por 1 hora e só funciona uma vez. $_ignore',
  ),
  _Email(
    file: 'invite',
    preview: 'Aceite o convite e crie sua senha.',
    title: 'Você recebeu um convite',
    paragraphs: [
      'Chamaram você para usar o Muitas Mãos, o app em que a família divide o '
          'cuidado de quem ama: remédios, receitas, consultas e exames.',
    ],
    button: 'Aceitar convite',
    linkType: 'invite',
    note: 'O link vale por 1 hora. Se não esperava por isso, pode ignorar.',
  ),
  _Email(
    file: 'email_change',
    preview: 'Confirme a troca de e-mail da sua conta.',
    title: 'Confirme a troca de e-mail',
    paragraphs: [
      'Pediram para trocar o e-mail da sua conta para '
          '<strong>{{ .NewEmail }}</strong>.',
      'Por segurança, a confirmação chega nos dois endereços, e os dois '
          'precisam confirmar.',
    ],
    button: 'Confirmar troca',
    linkType: 'email_change',
    note: 'O link vale por 1 hora. $_ignore',
  ),
  _Email(
    file: 'reauthentication',
    preview: 'Use este código para confirmar que é você.',
    title: 'Seu código de confirmação',
    paragraphs: ['Digite este código no app para confirmar que é você:'],
    code: true,
    note:
        'Não passe este código para ninguém. Se você não pediu, troque sua '
        'senha.',
  ),
  _Email(
    file: 'password_changed',
    preview: 'A senha da sua conta acabou de mudar.',
    title: 'Sua senha foi trocada',
    paragraphs: [
      'A senha da conta <strong>{{ .Email }}</strong> acabou de ser trocada.',
      'Se foi você, está tudo certo.',
    ],
    button: 'Não fui eu',
    note: 'O botão abre a página para criar outra senha.',
  ),
  _Email(
    file: 'email_changed',
    preview: 'O e-mail da sua conta mudou.',
    title: 'Seu e-mail foi trocado',
    paragraphs: [
      'O e-mail da sua conta mudou de <strong>{{ .OldEmail }}</strong> para '
          '<strong>{{ .Email }}</strong>.',
      'A partir de agora, use o endereço novo para entrar.',
    ],
    note:
        'Não foi você? Peça para alguém que cuida junto remover seu acesso no '
        'app até você recuperar a conta.',
  ),
];

String _render(_Email email) {
  final type = email.linkType;
  final href = type != null ? _link(type) : '{{ .SiteURL }}/esqueci-a-senha';
  final body = StringBuffer();
  for (final text in email.paragraphs) {
    body.writeln(
      '              <p style="margin:0 0 16px;font-family:$_font;'
      'font-size:16px;line-height:25px;color:$_ink;">$text</p>',
    );
  }
  if (email.code) {
    body.writeln(
      '              <p style="margin:8px 0 24px;padding:18px;'
      'background-color:$_cream;border-radius:14px;text-align:center;'
      "font-family:$_font;font-size:32px;line-height:38px;font-weight:800;"
      'letter-spacing:6px;color:$_teal;">{{ .Token }}</p>',
    );
  }
  if (email.button != null) {
    // Table button: Outlook ignores padding on links.
    body.writeln('''
              <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:8px 0 24px;">
                <tr>
                  <td align="center" bgcolor="$_orange" style="background-color:$_orange;border-radius:14px;">
                    <a href="$href" target="_blank" style="display:block;padding:17px 24px;font-family:$_font;font-size:17px;line-height:22px;font-weight:800;color:#FFFFFF;text-decoration:none;">${email.button}</a>
                  </td>
                </tr>
              </table>''');
  }
  final fallback = type == null
      ? ''
      : '''
              <p style="margin:0 0 6px;font-family:$_font;font-size:13px;line-height:20px;color:$_inkSoft;">O botão não abre? Copie este endereço no navegador:</p>
              <p style="margin:0 0 20px;font-family:$_font;font-size:12px;line-height:18px;word-break:break-all;"><a href="$href" style="color:$_teal;">$href</a></p>
''';

  return '''
<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="color-scheme" content="light">
  <meta name="supported-color-schemes" content="light">
  <title>${email.title}</title>
</head>
<body style="margin:0;padding:0;background-color:$_cream;">
  <div style="display:none;max-height:0;overflow:hidden;opacity:0;color:$_cream;">${email.preview}</div>
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" bgcolor="$_cream" style="background-color:$_cream;">
    <tr>
      <td align="center" style="padding:28px 14px 36px;">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:520px;">
          <tr>
            <td align="center" bgcolor="$_teal" style="background-color:$_teal;border-radius:24px 24px 0 0;padding:32px 24px 28px;">
              <a href="{{ .SiteURL }}" target="_blank" style="text-decoration:none;color:#FBF5E8;font-family:$_font;font-size:26px;font-weight:800;"><img src="{{ .SiteURL }}/email/logo.png" width="200" height="138" alt="Muitas Mãos" style="display:block;border:0;width:200px;height:138px;"></a>
            </td>
          </tr>
          <tr>
            <td bgcolor="#FFFFFF" style="background-color:#FFFFFF;border-radius:0 0 24px 24px;padding:34px 28px 26px;">
              <h1 style="margin:0 0 14px;font-family:$_font;font-size:26px;line-height:32px;font-weight:800;color:$_ink;">${email.title.replaceAll('e-mail', 'e&#8209;mail')}</h1>
$body$fallback              <p style="margin:0;padding-top:18px;border-top:1px solid $_line;font-family:$_font;font-size:13px;line-height:20px;color:$_inkSoft;">${email.note}</p>
            </td>
          </tr>
          <tr>
            <td align="center" style="padding:22px 20px 0;font-family:$_font;font-size:13px;line-height:20px;color:$_inkSoft;">
              Cuidar fica leve quando é de muitas mãos.<br>
              <a href="{{ .SiteURL }}" target="_blank" style="color:$_teal;font-weight:700;text-decoration:none;">Abrir o Muitas Mãos</a>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>
''';
}

void main() {
  final folder = Directory('../supabase/templates')
    ..createSync(recursive: true);
  for (final email in _emails) {
    File('${folder.path}/${email.file}.html').writeAsStringSync(_render(email));
  }
  stdout.writeln('${_emails.length} e-mails em ${folder.path}');
}
