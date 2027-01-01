import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:korindo/features/attendance/data/model/attendance.dart';
import 'package:korindo/features/attendance/data/repository/attendance_repository.dart';
import 'package:korindo/features/master_data/data/model/employee.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeSqlite db;
  late AttendanceRepository repo;
  const yoga = Employee(id: 1, employeeId: 'EMP1', name: 'Yoga');
  DateTime day(int d, int h, [int m = 0, int s = 0]) =>
      DateTime(2026, 12, d, h, m, s);
  List<Map<String, Object?>> rows() => db.tables['attendances']!;

  Future<void> record(
    AttendanceType type,
    DateTime now, [
    Employee employee = yoga,
  ]) => repo.record(
    employee: employee,
    type: type,
    photo: Uint8List.fromList([1]),
    latitude: -6.2,
    longitude: 106.8,
    radius: 12,
    now: now,
  );

  setUp(() {
    db = FakeSqlite();
    repo = AttendanceRepository(db);
  });

  test('check-in menulis record lengkap tanpa status upload', () async {
    final now = day(30, 8);
    await record(AttendanceType.checkIn, now);
    final r = rows().single;
    expect(r['unique_key'], 'EMP1-261230-${now.millisecondsSinceEpoch}');
    expect(r['attendance_date'], '2026-12-30');
    expect(r['check_in'], now.toUtc().toIso8601String());
    expect(r['status_check_in'], 1);
    expect(r['check_in_radius'], 12);
    expect(r['upload_status'], isNull);
  });

  test('check-in telat bernilai 0', () async {
    await record(AttendanceType.checkIn, day(30, 8, 0, 59));
    expect(rows().single['status_check_in'], 0);
  });

  test('check-out melengkapi record dan menjadi pending', () async {
    await record(AttendanceType.checkIn, day(30, 8));
    await record(AttendanceType.checkOut, day(30, 17));
    expect(rows().single['status_check_out'], 1);
    expect(rows().single['upload_status'], 'pending');
  });

  test('check-out sebelum 17:00 bernilai 0', () async {
    await record(AttendanceType.checkIn, day(30, 8));
    await record(AttendanceType.checkOut, day(30, 16, 59, 59));
    expect(rows().single['status_check_out'], 0);
  });

  test('menolak check-in ganda dan check-out ganda', () async {
    await record(AttendanceType.checkIn, day(30, 8));
    await expectLater(
      record(AttendanceType.checkIn, day(30, 9)),
      throwsStateError,
    );
    await record(AttendanceType.checkOut, day(30, 17));
    await expectLater(
      record(AttendanceType.checkOut, day(30, 18)),
      throwsStateError,
    );
    expect(rows(), hasLength(1));
  });

  test('menolak check-out tanpa check-in', () async {
    await expectLater(
      record(AttendanceType.checkOut, day(30, 17)),
      throwsStateError,
    );
    expect(rows(), isEmpty);
  });

  test('lewat tengah malam: record kemarin tetap tidak lengkap', () async {
    await record(AttendanceType.checkIn, day(30, 23, 59));
    await expectLater(
      record(AttendanceType.checkOut, day(31, 0, 5)),
      throwsStateError,
    );
    expect(rows().single['check_out'], isNull);
  });

  test('status hari ini per karyawan, record kemarin diabaikan', () async {
    db.tables['employees']!.addAll([
      employeeRow(1),
      employeeRow(2),
      employeeRow(3),
    ]);
    await record(AttendanceType.checkIn, day(29, 8));
    await record(AttendanceType.checkIn, day(30, 8));
    const two = Employee(id: 2, employeeId: 'EMP2', name: 'b');
    await record(AttendanceType.checkIn, day(30, 8), two);
    await record(AttendanceType.checkOut, day(30, 17), two);

    final list = await repo.todayList(day(30, 18));
    expect(list.map((i) => i.attendance?.status), [
      DayStatus.incomplete,
      DayStatus.done,
      null,
    ]);
  });

  test('query daftar tidak mengambil kolom BLOB', () async {
    await repo.todayList(day(30, 8));
    for (final q in db.queries) {
      expect(q.columns, isNotNull);
      expect(q.columns!.where((c) => c.contains('bytes')), isEmpty);
      expect(q.columns, isNot(contains('face_data')));
    }
  });
}
