import 'package:intl/intl.dart';

/// Formatting shared by the pages (dates, quantities and money in pt-BR).
abstract final class Format {
  static const weekdaysShort = [
    'Dom',
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
  ];
  static const weekdaysLetter = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
  static const weekdaysLong = [
    'domingo',
    'segunda',
    'terça',
    'quarta',
    'quinta',
    'sexta',
    'sábado',
  ];

  /// 0 = Sunday ... 6 = Saturday (same as the database).
  static int weekdayIndex(DateTime date) => date.weekday % 7;

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime today() => dateOnly(DateTime.now());

  static int daysBetween(DateTime from, DateTime to) =>
      dateOnly(to).difference(dateOnly(from)).inDays;

  /// "26/12"
  static String dayMonth(DateTime date) => DateFormat('dd/MM').format(date);

  /// "26 de dezembro"
  static String dayMonthLong(DateTime date) =>
      DateFormat("d 'de' MMMM").format(date);

  /// "26/12/2026"
  static String fullDate(DateTime date) =>
      DateFormat('dd/MM/yyyy').format(date);

  /// "14:30"
  static String time(DateTime date) => DateFormat('HH:mm').format(date);

  /// "Hoje", "Amanhã", "Ontem" or "Sex, 26/12".
  /// [from] is the current day; defaults to the clock.
  static String relativeDay(DateTime date, {DateTime? from}) {
    final diff = daysBetween(from ?? today(), date);
    return switch (diff) {
      0 => 'Hoje',
      1 => 'Amanhã',
      -1 => 'Ontem',
      _ => '${weekdaysShort[weekdayIndex(date)]}, ${dayMonth(date)}',
    };
  }

  /// "em 3 dias", "amanhã", "hoje", "há 2 dias".
  static String inDays(int days) => switch (days) {
    0 => 'hoje',
    1 => 'amanhã',
    -1 => 'ontem',
    > 1 => 'em $days dias',
    _ => 'há ${-days} dias',
  };

  /// 0.5 → "½", 1.5 → "1½", 2 → "2", 2.3 → "2,3".
  static String quantity(double value) {
    final whole = value.truncate();
    final cents = ((value - whole) * 100).round();
    final fraction = switch (cents) {
      0 => '',
      25 => '¼',
      50 => '½',
      75 => '¾',
      _ => null,
    };
    if (fraction == null) {
      return NumberFormat('#,##0.##', 'pt_BR').format(value);
    }
    if (whole == 0) return fraction.isEmpty ? '0' : fraction;
    return '$whole$fraction';
  }

  /// Plain number for text fields: 2 → "2", 2.5 → "2,5".
  static String number(double value) =>
      NumberFormat('0.##', 'pt_BR').format(value);

  /// Reads "2,5", "2.5" or "1.234,50". Null when empty or invalid.
  static double? parseNumber(String text) {
    var clean = text.trim();
    if (clean.isEmpty) return null;
    if (clean.contains(',')) {
      clean = clean.replaceAll('.', '').replaceAll(',', '.');
    }
    return double.tryParse(clean);
  }

  static final _money = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

  static String money(double value) => _money.format(value);

  /// Days of the week a dose is taken: "Todo dia", "Seg a sex", "Seg, Qua e Sex".
  static String weekdays(Set<int> days) {
    if (days.length == 7) return 'Todo dia';
    if (days.length == 5 && days.containsAll({1, 2, 3, 4, 5})) {
      return 'Seg a sex';
    }
    if (days.length == 2 && days.containsAll({0, 6})) return 'Fim de semana';
    final names = (days.toList()..sort()).map((d) => weekdaysShort[d]).toList();
    if (names.length == 1) return names.first;
    return '${names.sublist(0, names.length - 1).join(', ')} e ${names.last}';
  }

  /// Removes accents and lowercases, to compare and search text.
  static String plain(String text) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    final lower = text.toLowerCase();
    final buffer = StringBuffer();
    for (final char in lower.split('')) {
      final index = from.indexOf(char);
      buffer.write(index == -1 ? char : to[index]);
    }
    return buffer.toString();
  }

  /// "LOSARTANA POTÁSSICA" → "Losartana Potássica".
  static String titleCase(String text) {
    const small = {'de', 'da', 'do', 'das', 'dos', 'e', 'com', 'para'};
    final words = text.toLowerCase().split(RegExp(r'\s+'));
    return [
      for (final (index, word) in words.indexed)
        if (word.isEmpty)
          word
        else if (index > 0 && small.contains(word))
          word
        else if (RegExp(r'[\d/.]').hasMatch(word) || word.length <= 3)
          // Codes and acronyms: "T4", "S/A", "EMS".
          word.toUpperCase()
        else
          word[0].toUpperCase() + word.substring(1),
    ].join(' ');
  }
}
