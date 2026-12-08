import 'package:intl/intl.dart';
import 'app_i18n.dart';

final NumberFormat _euroDe = NumberFormat.currency(
  locale: 'de_DE',
  symbol: '€',
  decimalDigits: 2,
);
final DateFormat _dateSlash = DateFormat('dd/MM/yyyy');
final DateFormat _dateDot = DateFormat('dd.MM.yyyy');
final DateFormat _dateTimeSlash = DateFormat('dd/MM/yyyy HH:mm');
final DateFormat _dateTimeDot = DateFormat('dd.MM.yyyy HH:mm');

String formatMoney(Object? value) => _euroDe
    .format(num.tryParse('${value ?? 0}') ?? 0)
    .replaceAll('\u00A0', ' ');

String formatDate(DateTime value) =>
    (AppI18n.instance.value == AppLang.de ? _dateDot : _dateSlash)
        .format(value);

String formatDateTime(DateTime value) =>
    (AppI18n.instance.value == AppLang.de ? _dateTimeDot : _dateTimeSlash)
        .format(value);
