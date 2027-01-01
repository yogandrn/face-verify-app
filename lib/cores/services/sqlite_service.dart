import 'package:sqflite/sqflite.dart';

import '../configs/app_constants.dart';

typedef Row = Map<String, Object?>;

class SqliteService {
  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async => openDatabase(
    '${await getDatabasesPath()}/${AppConstants.dbName}',
    version: 1,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, _) async {
      await db.execute('''
CREATE TABLE ${Tables.employees} (
  ${EmployeeCol.id} INTEGER PRIMARY KEY,
  ${EmployeeCol.employeeId} TEXT NOT NULL UNIQUE,
  ${EmployeeCol.name} TEXT NOT NULL,
  ${EmployeeCol.faceUrl} TEXT,
  ${EmployeeCol.faceBytes} BLOB,
  ${EmployeeCol.faceData} BLOB,
  ${EmployeeCol.lastSync} TEXT
)''');
      await db.execute('''
CREATE TABLE ${Tables.attendances} (
  ${AttendanceCol.id} INTEGER PRIMARY KEY AUTOINCREMENT,
  ${AttendanceCol.employeeId} INTEGER NOT NULL REFERENCES ${Tables.employees}(${EmployeeCol.id}),
  ${AttendanceCol.uniqueKey} TEXT NOT NULL UNIQUE,
  ${AttendanceCol.date} TEXT NOT NULL,
  ${AttendanceCol.checkIn} TEXT,
  ${AttendanceCol.checkOut} TEXT,
  ${AttendanceCol.checkInImageBytes} BLOB,
  ${AttendanceCol.checkOutImageBytes} BLOB,
  ${AttendanceCol.statusCheckIn} INTEGER,
  ${AttendanceCol.statusCheckOut} INTEGER,
  ${AttendanceCol.checkInLatitude} REAL,
  ${AttendanceCol.checkInLongitude} REAL,
  ${AttendanceCol.checkOutLatitude} REAL,
  ${AttendanceCol.checkOutLongitude} REAL,
  ${AttendanceCol.checkInRadius} REAL,
  ${AttendanceCol.checkOutRadius} REAL,
  ${AttendanceCol.uploadStatus} TEXT,
  ${AttendanceCol.uploadedAt} TEXT,
  UNIQUE (${AttendanceCol.employeeId}, ${AttendanceCol.date})
)''');
    },
  );

  Future<int> insert(String table, Row values) async =>
      (await database).insert(table, values);

  Future<int> update(
    String table,
    Row values, {
    required String where,
    required List<Object?> whereArgs,
  }) async => (await database).update(
    table,
    values,
    where: where,
    whereArgs: whereArgs,
  );

  Future<int> delete(
    String table, {
    required String where,
    required List<Object?> whereArgs,
  }) async =>
      (await database).delete(table, where: where, whereArgs: whereArgs);

  Future<List<Row>> query(
    String table, {
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) async => (await database).query(
    table,
    columns: columns,
    where: where,
    whereArgs: whereArgs,
    orderBy: orderBy,
    limit: limit,
  );

  /// Update dulu, insert jika tidak ada. Bukan REPLACE.
  Future<void> upsertById(String table, Row values) async {
    await (await database).transaction((txn) async {
      final count = await txn.update(
        table,
        values,
        where: 'id = ?',
        whereArgs: [values['id']],
      );
      if (count == 0) await txn.insert(table, values);
    });
  }
}
