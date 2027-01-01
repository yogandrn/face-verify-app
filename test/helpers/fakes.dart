import 'dart:typed_data';
import 'package:korindo/cores/services/sqlite_service.dart';
import 'package:korindo/cores/services/supabase_service.dart';

/// SQLite di memori. Hanya mengerti "kolom = ?" dan "kolom IS NOT NULL".
class FakeSqlite extends SqliteService {
  final tables = <String, List<Row>>{'employees': [], 'attendances': []};
  final queries = <({String table, List<String>? columns, String? orderBy})>[];
  var _nextId = 100;

  bool _matches(Row row, String? where, List<Object?>? args) {
    if (where == null) return true;
    var i = 0;
    final results = where.split(' AND ').map((clause) {
      final column = clause.split(' ').first;
      if (clause.endsWith('IS NOT NULL')) return row[column] != null;
      if (clause.endsWith('= ?')) return row[column] == args![i++];
      throw UnsupportedError(clause);
    }).toList();
    return results.every((match) => match);
  }

  @override
  Future<List<Row>> query(
    String table, {
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    queries.add((table: table, columns: columns, orderBy: orderBy));
    return [
      for (final r in tables[table]!)
        if (_matches(r, where, whereArgs))
          columns == null ? {...r} : {for (final c in columns) c: r[c]},
    ];
  }

  @override
  Future<int> insert(String table, Row values) async {
    final id = _nextId++;
    tables[table]!.add({'id': id, ...values});
    return id;
  }

  @override
  Future<int> update(
    String table,
    Row values, {
    required String where,
    required List<Object?> whereArgs,
  }) async {
    final found = tables[table]!
        .where((r) => _matches(r, where, whereArgs))
        .toList();
    for (final row in found) {
      row.addAll(values);
    }
    return found.length;
  }

  @override
  Future<void> upsertById(String table, Row values) async {
    final count = await update(
      table,
      values,
      where: 'id = ?',
      whereArgs: [values['id']],
    );
    if (count == 0) tables[table]!.add({...values});
  }
}

class FakeSupabase extends SupabaseService {
  /// Kembalikan error untuk menggagalkan operasi tertentu.
  Object? Function(String op, String key)? fail;

  List<Map<String, dynamic>> employees = [];
  String? selectedColumns;
  final uploads = <({String bucket, String path, bool overwrite})>[];
  final upserts = <({Map<String, dynamic> values, String onConflict})>[];
  final updates = <({int id, Map<String, dynamic> values})>[];
  final downloads = <String>[];
  final removed = <String>[];

  void _check(String op, String key) {
    final error = fail?.call(op, key);
    if (error != null) throw error;
  }

  @override
  Future<List<Map<String, dynamic>>> selectAll(
    String table, {
    String columns = '*',
    String orderBy = 'id',
  }) async {
    _check('selectAll', table);
    selectedColumns = columns;
    return employees;
  }

  @override
  Future<Map<String, dynamic>?> findById(String table, int id) async {
    _check('findById', '$id');
    return employees.where((e) => e['id'] == id).firstOrNull;
  }

  @override
  Future<Map<String, dynamic>> insert(
    String table,
    Map<String, dynamic> values,
  ) async {
    _check('insert', table);
    return {'id': 1, ...values};
  }

  @override
  Future<void> update(String table, int id, Map<String, dynamic> values) async {
    _check('update', '$id');
    updates.add((id: id, values: values));
  }

  @override
  Future<void> upsert(
    String table,
    Map<String, dynamic> values, {
    required String onConflict,
  }) async {
    _check('upsert', values['unique_key'] as String);
    upserts.add((values: values, onConflict: onConflict));
  }

  @override
  Future<void> upload(
    String bucket,
    String path,
    Uint8List bytes, {
    bool overwrite = false,
  }) async {
    _check('upload', path);
    uploads.add((bucket: bucket, path: path, overwrite: overwrite));
  }

  @override
  Future<Uint8List> download(String bucket, String path) async {
    _check('download', path);
    downloads.add(path);
    return Uint8List.fromList([9]);
  }

  @override
  Future<void> removeFile(String bucket, String path) async {
    _check('remove', path);
    removed.add(path);
  }
}

Row employeeRow(
  int id, {
  String? name,
  String? faceUrl,
  Object? faceData,
  String? lastSync,
}) => {
  'id': id,
  'employee_id': 'EMP$id',
  'name': name ?? 'Nama $id',
  'face_url': faceUrl,
  'face_bytes': faceData == null ? null : Uint8List.fromList([1]),
  'face_data': faceData,
  'last_sync': lastSync,
};
