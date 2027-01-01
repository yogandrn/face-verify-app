import 'package:intl/intl.dart';

extension DateTimeFormatting on DateTime {
  String get dateKey => DateFormat('yyyy-MM-dd').format(toLocal());
  String get compactDate => DateFormat('yyMMdd').format(toLocal());
  String get hourMinute => DateFormat('HH:mm').format(toLocal());
}
