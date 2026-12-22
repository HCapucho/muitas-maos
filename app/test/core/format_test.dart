import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:muitas_maos/core/format/format.dart';

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'pt_BR';
    await initializeDateFormatting('pt_BR');
  });

  test('quantities use fractions for halves and quarters', () {
    expect(Format.quantity(0.5), '½');
    expect(Format.quantity(1.5), '1½');
    expect(Format.quantity(0.25), '¼');
    expect(Format.quantity(2), '2');
    expect(Format.quantity(2.3), '2,3');
  });

  test('numbers typed with comma or dot are read', () {
    expect(Format.parseNumber('2,5'), 2.5);
    expect(Format.parseNumber('2.5'), 2.5);
    expect(Format.parseNumber('1.234,50'), 1234.5);
    expect(Format.parseNumber(''), isNull);
    expect(Format.parseNumber('abc'), isNull);
  });

  test('days of the week read naturally', () {
    expect(Format.weekdays({0, 1, 2, 3, 4, 5, 6}), 'Todo dia');
    expect(Format.weekdays({1, 2, 3, 4, 5}), 'Seg a sex');
    expect(Format.weekdays({0, 6}), 'Fim de semana');
    expect(Format.weekdays({5, 1, 3}), 'Seg, Qua e Sex');
    expect(Format.weekdays({6}), 'Sáb');
  });

  test('ANVISA names become title case, keeping codes', () {
    expect(Format.titleCase('LOSARTANA POTÁSSICA'), 'Losartana Potássica');
    expect(Format.titleCase('PURAN T4'), 'Puran T4');
    expect(Format.titleCase('EMS S/A'), 'EMS S/A');
    expect(
      Format.titleCase('CLORIDRATO DE METFORMINA'),
      'Cloridrato de Metformina',
    );
  });

  test('plain text ignores accents and case', () {
    expect(Format.plain('Potássica ÇÃO'), 'potassica cao');
  });
}
