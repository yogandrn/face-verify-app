import '../../../../cores/configs/app_constants.dart';

enum AttendanceType {
  checkIn('Check In'),
  checkOut('Check Out');

  const AttendanceType(this.label);
  final String label;
}

enum DayStatus {
  none('Belum presensi'),
  incomplete('Belum tuntas'),
  done('Selesai');

  const DayStatus(this.label);
  final String label;
}

class Attendance {
  const Attendance({
    required this.employeeId,
    required this.uniqueKey,
    required this.date,
    this.checkIn,
    this.checkOut,
  });

  static const startHour = 8, endHour = 17;

  final int employeeId;
  final String uniqueKey, date;
  final DateTime? checkIn, checkOut;

  DayStatus get status => checkOut != null
      ? DayStatus.done
      : checkIn != null
      ? DayStatus.incomplete
      : DayStatus.none;

  int get lateMinutes => checkIn == null ? 0 : lateMinutesFor(checkIn!);
  int get earlyLeaveMinutes =>
      checkOut == null ? 0 : earlyMinutesFor(checkOut!);

  Duration? get workDuration {
    if (checkIn == null || checkOut == null) return null;
    final minutes = _seconds(
      checkOut!,
    ).difference(_seconds(checkIn!)).inMinutes;
    return Duration(minutes: minutes < 0 ? 0 : minutes);
  }

  static int lateMinutesFor(DateTime time) {
    final t = _seconds(time);
    return _ceilMinutes(
      t.difference(DateTime(t.year, t.month, t.day, startHour)),
    );
  }

  static int earlyMinutesFor(DateTime time) {
    final t = _seconds(time);
    return _ceilMinutes(
      DateTime(t.year, t.month, t.day, endHour).difference(t),
    );
  }

  /// Waktu lokal dengan presisi detik.
  static DateTime _seconds(DateTime time) {
    final t = time.toLocal();
    return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
  }

  static int _ceilMinutes(Duration d) =>
      d.inSeconds <= 0 ? 0 : (d.inSeconds + 59) ~/ 60;

  factory Attendance.fromMap(Map<String, Object?> map) {
    DateTime? time(String key) =>
        map[key] == null ? null : DateTime.parse(map[key] as String);
    return Attendance(
      employeeId: map[AttendanceCol.employeeId] as int,
      uniqueKey: map[AttendanceCol.uniqueKey] as String,
      date: map[AttendanceCol.date] as String,
      checkIn: time(AttendanceCol.checkIn),
      checkOut: time(AttendanceCol.checkOut),
    );
  }
}
