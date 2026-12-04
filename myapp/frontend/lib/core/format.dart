import 'package:intl/intl.dart';

final _money = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);
final _date = DateFormat('dd/MM/yyyy');
final _dateTime = DateFormat('dd/MM/yyyy HH:mm');

String formatMoney(Object? value) =>
    _money.format(num.tryParse('${value ?? 0}') ?? 0);
String formatDate(DateTime value) => _date.format(value);
String formatDateTime(DateTime value) => _dateTime.format(value);
