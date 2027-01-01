import 'package:flutter_test/flutter_test.dart';
import 'package:korindo/features/attendance/data/model/attendance.dart';

DateTime at(int h, int m, [int s = 0, int ms = 0]) =>
    DateTime(2026, 12, 30, h, m, s, ms);

Attendance record(DateTime? checkIn, DateTime? checkOut) => Attendance(
  employeeId: 1,
  uniqueKey: 'k',
  date: '2026-12-30',
  checkIn: checkIn,
  checkOut: checkOut,
);

void main() {
  // baris tabel PRD §6: masuk, pulang, jam kerja (menit), telat, pulang awal
  for (final (masuk, pulang, kerja, telat, awal) in [
    (at(8, 0), at(17, 0), 540, 0, 0),
    (at(8, 15), at(17, 0), 525, 15, 0),
    (at(8, 0), at(16, 30), 510, 0, 30),
  ]) {
    test('tabel PRD: kerja $kerja, telat $telat, pulang awal $awal', () {
      final a = record(masuk, pulang);
      expect(a.workDuration!.inMinutes, kerja);
      expect(a.lateMinutes, telat);
      expect(a.earlyLeaveMinutes, awal);
    });
  }

  test('batas detik: dibulatkan ke atas, milidetik diabaikan', () {
    expect(Attendance.lateMinutesFor(at(8, 0, 0, 999)), 0);
    expect(Attendance.lateMinutesFor(at(8, 0, 1)), 1);
    expect(Attendance.lateMinutesFor(at(8, 0, 59)), 1);
    expect(Attendance.lateMinutesFor(at(8, 1, 1)), 2);
    expect(Attendance.earlyMinutesFor(at(16, 59, 59)), 1);
    expect(Attendance.earlyMinutesFor(at(17, 0)), 0);
  });

  test('hasil negatif menjadi nol', () {
    expect(Attendance.lateMinutesFor(at(7, 0)), 0);
    expect(Attendance.earlyMinutesFor(at(18, 0)), 0);
    expect(record(at(10, 0), at(9, 0)).workDuration, Duration.zero);
  });

  test('jam kerja membulatkan menit ke bawah', () {
    expect(record(at(8, 0), at(8, 1, 59)).workDuration!.inMinutes, 1);
  });

  test('status dan nilai saat record belum lengkap', () {
    expect(record(null, null).status, DayStatus.none);
    expect(record(at(8, 0), null).status, DayStatus.incomplete);
    expect(record(at(8, 0), at(17, 0)).status, DayStatus.done);
    final open = record(at(8, 0), null);
    expect(open.workDuration, isNull);
    expect(open.earlyLeaveMinutes, 0);
  });

  test('fromMap membaca ISO UTC dan nilai null', () {
    final a = Attendance.fromMap({
      'employee_id': 1,
      'unique_key': 'k',
      'attendance_date': '2026-12-30',
      'check_in': at(8, 15).toUtc().toIso8601String(),
      'check_out': null,
    });
    expect(a.lateMinutes, 15);
    expect(a.checkOut, isNull);
  });
}
