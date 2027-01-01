import '../../../../cores/configs/app_constants.dart';
import '../../../../cores/extensions/date_time_ext.dart';
import '../../../../cores/services/sqlite_service.dart';
import '../../../attendance/data/model/attendance.dart';
import '../../../master_data/data/model/employee.dart';
import '../model/history_record.dart';

class HistoryRepository {
  HistoryRepository(this._sqlite);
  final SqliteService _sqlite;

  Future<List<Employee>> employees() async {
    final rows = await _sqlite.query(
      Tables.employees,
      columns: [EmployeeCol.id, EmployeeCol.employeeId, EmployeeCol.name],
      orderBy: '${EmployeeCol.name} COLLATE NOCASE',
    );
    return rows.map(Employee.fromMap).toList();
  }

  /// [employeeId] null = semua karyawan.
  Future<List<HistoryRecord>> records(DateTime date, {int? employeeId}) async {
    final byId = {for (final e in await employees()) e.id: e};
    final rows = await _sqlite.query(
      Tables.attendances,
      columns: [
        AttendanceCol.employeeId,
        AttendanceCol.uniqueKey,
        AttendanceCol.date,
        AttendanceCol.checkIn,
        AttendanceCol.checkOut,
        AttendanceCol.uploadStatus,
      ],
      where: [
        '${AttendanceCol.date} = ?',
        if (employeeId != null) '${AttendanceCol.employeeId} = ?',
      ].join(' AND '),
      whereArgs: [date.dateKey, if (employeeId != null) employeeId],
      orderBy: '${AttendanceCol.checkIn} DESC',
    );
    return [
      for (final row in rows)
        (
          attendance: Attendance.fromMap(row),
          employee: byId[row[AttendanceCol.employeeId]]!,
          uploadStatus: row[AttendanceCol.uploadStatus] as String?,
        ),
    ];
  }
}
