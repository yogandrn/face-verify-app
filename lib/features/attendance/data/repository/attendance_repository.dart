import 'dart:typed_data';
import 'package:korindo/cores/configs/app_constants.dart';
import 'package:korindo/cores/services/sqlite_service.dart';

import '../../../../cores/extensions/date_time_ext.dart';
import '../../../master_data/data/model/employee.dart';
import '../model/attendance.dart';

typedef EmployeeToday = ({Employee employee, Attendance? attendance});

class AttendanceRepository {
  AttendanceRepository(this._sqlite);
  final SqliteService _sqlite;

  // tanpa kolom BLOB foto
  static const _columns = [
    AttendanceCol.employeeId,
    AttendanceCol.uniqueKey,
    AttendanceCol.date,
    AttendanceCol.checkIn,
    AttendanceCol.checkOut,
  ];

  Future<List<EmployeeToday>> todayList(DateTime now) async {
    final employees = await _sqlite.query(
      Tables.employees,
      columns: [
        EmployeeCol.id,
        EmployeeCol.employeeId,
        EmployeeCol.name,
        EmployeeCol.faceUrl,
      ],
      orderBy: '${EmployeeCol.name} COLLATE NOCASE',
    );
    final rows = await _sqlite.query(
      Tables.attendances,
      columns: _columns,
      where: '${AttendanceCol.date} = ?',
      whereArgs: [now.dateKey],
    );
    final byEmployee = {
      for (final a in rows.map(Attendance.fromMap)) a.employeeId: a,
    };
    return [
      for (final e in employees.map(Employee.fromMap))
        (employee: e, attendance: byEmployee[e.id]),
    ];
  }

  Future<Attendance?> find(int employeeId, DateTime now) async {
    final rows = await _sqlite.query(
      Tables.attendances,
      columns: _columns,
      where: '${AttendanceCol.employeeId} = ? AND ${AttendanceCol.date} = ?',
      whereArgs: [employeeId, now.dateKey],
    );
    return rows.isEmpty ? null : Attendance.fromMap(rows.first);
  }

  Future<void> record({
    required Employee employee,
    required AttendanceType type,
    required Uint8List photo,
    required double latitude,
    required double longitude,
    required double radius,
    required DateTime now,
  }) async {
    final existing = await find(employee.id, now);
    final time = now.toUtc().toIso8601String();

    if (type == AttendanceType.checkIn) {
      if (existing != null) throw StateError('Sudah check-in hari ini');
      await _sqlite.insert(Tables.attendances, {
        AttendanceCol.employeeId: employee.id,
        AttendanceCol.uniqueKey:
            '${employee.employeeId}-${now.compactDate}-${now.millisecondsSinceEpoch}',
        AttendanceCol.date: now.dateKey,
        AttendanceCol.checkIn: time,
        AttendanceCol.checkInImageBytes: photo,
        AttendanceCol.statusCheckIn: Attendance.lateMinutesFor(now) > 0 ? 0 : 1,
        AttendanceCol.checkInLatitude: latitude,
        AttendanceCol.checkInLongitude: longitude,
        AttendanceCol.checkInRadius: radius,
      });
      return;
    }

    if (existing == null) throw StateError('Belum check-in hari ini');
    if (existing.checkOut != null) {
      throw StateError('Sudah check-out hari ini');
    }
    await _sqlite.update(
      Tables.attendances,
      {
        AttendanceCol.checkOut: time,
        AttendanceCol.checkOutImageBytes: photo,
        AttendanceCol.statusCheckOut: Attendance.earlyMinutesFor(now) > 0
            ? 0
            : 1,
        AttendanceCol.checkOutLatitude: latitude,
        AttendanceCol.checkOutLongitude: longitude,
        AttendanceCol.checkOutRadius: radius,
        AttendanceCol.uploadStatus: UploadStatus.pending,
      },
      where: '${AttendanceCol.uniqueKey} = ?',
      whereArgs: [existing.uniqueKey],
    );
  }
}
