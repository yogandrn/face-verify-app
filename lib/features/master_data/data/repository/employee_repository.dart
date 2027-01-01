import 'package:flutter/foundation.dart';

import '../../../../cores/configs/app_constants.dart';
import '../../../../cores/services/sqlite_service.dart';
import '../../../../cores/services/supabase_service.dart';
import '../model/employee.dart';

typedef LocalSummary = ({int employees, int faces, DateTime? lastSync});

class EmployeeRepository {
  EmployeeRepository(this._supabase, this._sqlite);
  final SupabaseService _supabase;
  final SqliteService _sqlite;

  Future<List<Employee>> fetchAll() async {
    final rows = await _supabase.selectAll(
      Tables.employees,
      columns: 'id,employee_id,name,face_url',
    );
    return rows.map(Employee.fromSupabase).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<Employee> findById(int id) async {
    final row = await _supabase.findById(Tables.employees, id);
    if (row == null) throw StateError('Karyawan tidak ditemukan');
    return Employee.fromSupabase(row);
  }

  Future<Employee?> findLocal(int id) async {
    final rows = await _sqlite.query(
      Tables.employees,
      where: '${EmployeeCol.id} = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : Employee.fromMap(rows.first);
  }

  /// Server dulu: jika gagal, lokal tidak ditulis.
  Future<void> add(String employeeId, String name) async {
    final row = await _supabase.insert(Tables.employees, {
      EmployeeCol.employeeId: employeeId,
      EmployeeCol.name: name,
    });
    await _sqlite.upsertById(
      Tables.employees,
      Employee.fromSupabase(row).toMap(),
    );
  }

  Future<LocalSummary> localSummary() async {
    final all = await _sqlite.query(
      Tables.employees,
      columns: [EmployeeCol.lastSync],
    );
    final faces = await _sqlite.query(
      Tables.employees,
      columns: [EmployeeCol.id],
      where: '${EmployeeCol.faceData} IS NOT NULL',
    );
    final syncs = [
      for (final r in all)
        if (r[EmployeeCol.lastSync] case final String s) DateTime.parse(s),
    ]..sort();
    return (
      employees: all.length,
      faces: faces.length,
      lastSync: syncs.isEmpty ? null : syncs.last,
    );
  }

  Future<Uint8List> facePhoto(Employee e) async {
    final local = await findLocal(e.id);
    final bytes = local?.faceBytes;
    if (bytes != null && local!.faceUrl == e.faceUrl) return bytes;
    return _supabase.download(Buckets.faces, e.faceUrl!);
  }

  Future<void> saveFace(
    Employee e,
    Uint8List jpeg,
    Float32List embedding,
  ) async {
    final path = '${e.employeeId}/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _supabase.upload(Buckets.faces, path, jpeg);
    await _supabase.update(Tables.employees, e.id, {
      EmployeeCol.faceUrl: path,
      EmployeeCol.faceData: embedding.toList(),
    });
    if (e.hasFace) {
      try {
        await _supabase.removeFile(Buckets.faces, e.faceUrl!);
      } catch (error) {
        debugPrint('Hapus foto lama gagal: $error');
      }
    }
    await _sqlite.upsertById(
      Tables.employees,
      Employee(
        id: e.id,
        employeeId: e.employeeId,
        name: e.name,
        faceUrl: path,
        faceBytes: jpeg,
        faceData: embedding,
      ).toMap(),
    );
  }
}
