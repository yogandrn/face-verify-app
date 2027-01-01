import 'package:flutter/foundation.dart';

import '../configs/app_constants.dart';
import 'image_handler.dart';
import 'ml_service.dart';
import 'sqlite_service.dart';
import 'supabase_service.dart';

typedef SyncProgress = ({int done, int total, String status});

class SyncDataService {
  SyncDataService(this._supabase, this._sqlite, this._ml);
  final SupabaseService _supabase;
  final SqliteService _sqlite;
  final MlService _ml;

  final _progress = ValueNotifier<SyncProgress>((
    done: 0,
    total: 0,
    status: '',
  ));
  ValueListenable<SyncProgress> get progress => _progress;
  Future<int>? _running;

  /// Mengembalikan jumlah item gagal. Panggilan ganda memakai proses yang sama.
  Future<int> sync() =>
      _running ??= _sync().whenComplete(() => _running = null);

  Future<int> _sync() async {
    _progress.value = (done: 0, total: 0, status: 'Mengambil data');
    final rows = await _supabase.selectAll(Tables.employees);
    var failed = 0;
    for (var i = 0; i < rows.length; i++) {
      try {
        await _syncOne(rows[i]);
      } catch (e, s) {
        failed++;
        debugPrint('Sync gagal: $e\n$s');
      }
      _progress.value = (
        done: i + 1,
        total: rows.length,
        status: 'Sinkronisasi',
      );
    }
    return failed;
  }

  Future<void> _syncOne(Map<String, dynamic> remote) async {
    final id = remote[EmployeeCol.id] as int;
    final url = remote[EmployeeCol.faceUrl] as String?;
    final values = <String, Object?>{
      EmployeeCol.id: id,
      EmployeeCol.employeeId: remote[EmployeeCol.employeeId],
      EmployeeCol.name: remote[EmployeeCol.name],
      EmployeeCol.faceUrl: url,
      EmployeeCol.lastSync: DateTime.now().toUtc().toIso8601String(),
    };

    if (url == null || url.isEmpty) {
      values[EmployeeCol.faceBytes] = null;
      values[EmployeeCol.faceData] = null;
    } else {
      final local = await _sqlite.query(
        Tables.employees,
        where: '${EmployeeCol.id} = ?',
        whereArgs: [id],
      );
      final complete =
          local.isNotEmpty &&
          local.first[EmployeeCol.faceUrl] == url &&
          local.first[EmployeeCol.faceBytes] != null &&
          local.first[EmployeeCol.faceData] != null;
      if (!complete) {
        final bytes = await _supabase.download(Buckets.faces, url);
        final server = remote[EmployeeCol.faceData] as List?;
        Float32List embedding;
        if (server != null && server.length == MlService.outputSize) {
          embedding = ImageHandler.listToEmbedding(server);
        } else {
          await _ml.initialize();
          embedding = await _ml.predictFromImageBytes(bytes);
        }
        values[EmployeeCol.faceBytes] = bytes;
        values[EmployeeCol.faceData] = ImageHandler.embeddingToBytes(embedding);
      }
    }
    await _sqlite.upsertById(Tables.employees, values);
  }

  void dispose() => _progress.dispose();
}
