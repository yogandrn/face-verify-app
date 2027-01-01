import 'package:flutter/foundation.dart';

import '../../../../cores/configs/app_constants.dart';
import '../../../../cores/services/sqlite_service.dart';
import '../../../../cores/services/supabase_service.dart';
import '../model/upload_item.dart';

class UploadRepository {
  UploadRepository(this._supabase, this._sqlite);
  final SupabaseService _supabase;
  final SqliteService _sqlite;
  Future<UploadResult>? _running;

  /// Semua record lengkap, apa pun statusnya, tanpa kolom BLOB.
  Future<List<UploadItem>> items() async {
    final people = await _sqlite.query(
      Tables.employees,
      columns: [EmployeeCol.id, EmployeeCol.name],
    );
    final names = {
      for (final p in people)
        p[EmployeeCol.id] as int: p[EmployeeCol.name] as String,
    };
    final rows = await _sqlite.query(
      Tables.attendances,
      columns: [
        AttendanceCol.employeeId,
        AttendanceCol.uniqueKey,
        AttendanceCol.date,
        AttendanceCol.uploadStatus,
        AttendanceCol.uploadedAt,
      ],
      where: '${AttendanceCol.checkOut} IS NOT NULL',
      orderBy: '${AttendanceCol.date} DESC',
    );
    return [
      for (final r in rows)
        (
          uniqueKey: r[AttendanceCol.uniqueKey] as String,
          name: names[r[AttendanceCol.employeeId]] ?? '-',
          date: r[AttendanceCol.date] as String,
          status:
              r[AttendanceCol.uploadStatus] as String? ?? UploadStatus.pending,
          uploadedAt: DateTime.tryParse(
            r[AttendanceCol.uploadedAt] as String? ?? '',
          ),
        ),
    ];
  }

  /// Panggilan ganda memakai proses yang sedang berjalan.
  Future<UploadResult> uploadAll({void Function(int, int)? onProgress}) =>
      _running ??= _uploadAll(onProgress).whenComplete(() => _running = null);

  Future<UploadResult> _uploadAll(void Function(int, int)? onProgress) async {
    final waiting = [
      for (final i in await items())
        if (i.status != UploadStatus.uploaded) i,
    ];
    final succeeded = <UploadItem>[];
    final failed = <({UploadItem item, Object error})>[];
    onProgress?.call(0, waiting.length);

    for (var i = 0; i < waiting.length; i++) {
      final item = waiting[i];
      try {
        await _uploadOne(item.uniqueKey);
        await _mark(item.uniqueKey, {
          AttendanceCol.uploadStatus: UploadStatus.uploaded,
          AttendanceCol.uploadedAt: DateTime.now().toUtc().toIso8601String(),
        });
        succeeded.add(item);
      } catch (e, s) {
        debugPrint('Upload gagal ${item.uniqueKey}: $e\n$s');
        await _mark(item.uniqueKey, {
          AttendanceCol.uploadStatus: UploadStatus.failed,
        });
        failed.add((item: item, error: e));
      }
      onProgress?.call(i + 1, waiting.length);
    }
    return (succeeded: succeeded, failed: failed);
  }

  Future<void> _mark(String key, Row values) => _sqlite.update(
    Tables.attendances,
    values,
    where: '${AttendanceCol.uniqueKey} = ?',
    whereArgs: [key],
  );

  Future<void> _uploadOne(String key) async {
    // satu baris per query agar foto tidak menumpuk di memori
    final row = (await _sqlite.query(
      Tables.attendances,
      where: '${AttendanceCol.uniqueKey} = ?',
      whereArgs: [key],
    )).single;
    final inPath = '${key}_in.jpg', outPath = '${key}_out.jpg';

    Future<void> photo(String path, String column) => _supabase.upload(
      Buckets.attendance,
      path,
      row[column]! as Uint8List,
      overwrite: true,
    );
    await photo(inPath, AttendanceCol.checkInImageBytes);
    await photo(outPath, AttendanceCol.checkOutImageBytes);

    await _supabase.upsert(Tables.attendances, {
      for (final column in const [
        AttendanceCol.employeeId,
        AttendanceCol.uniqueKey,
        AttendanceCol.date,
        AttendanceCol.checkIn,
        AttendanceCol.checkOut,
        AttendanceCol.statusCheckIn,
        AttendanceCol.statusCheckOut,
        AttendanceCol.checkInLatitude,
        AttendanceCol.checkInLongitude,
        AttendanceCol.checkOutLatitude,
        AttendanceCol.checkOutLongitude,
        AttendanceCol.checkInRadius,
        AttendanceCol.checkOutRadius,
      ])
        column: row[column],
      AttendanceCol.checkInImagePath: inPath,
      AttendanceCol.checkOutImagePath: outPath,
    }, onConflict: AttendanceCol.uniqueKey);
  }
}
