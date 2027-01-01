import 'package:korindo/cores/configs/app_constants.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../master_data/provider/safe_notifier.dart';
import '../data/model/upload_item.dart';
import '../data/repository/upload_repository.dart';

class UploadProvider extends SafeNotifier {
  UploadProvider(this._repo);
  final UploadRepository _repo;

  List<UploadItem> items = [];
  UploadResult? result;
  bool loading = false, uploading = false;
  int done = 0, total = 0;
  String? error;

  List<UploadItem> get waiting =>
      items.where((i) => i.status != UploadStatus.uploaded).toList();
  int get uploadedCount => items.length - waiting.length;
  DateTime? get lastUpload {
    final times = items.map((i) => i.uploadedAt).nonNulls.toList()..sort();
    return times.isEmpty ? null : times.last;
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      items = await _repo.items();
    } catch (e) {
      error = friendlyError(e);
    }
    loading = false;
    notifyListeners();
  }

  Future<void> upload() async {
    if (uploading) return;
    uploading = true;
    result = null;
    error = null;
    done = total = 0;
    notifyListeners();
    try {
      result = await _repo.uploadAll(
        onProgress: (d, t) {
          done = d;
          total = t;
          notifyListeners();
        },
      );
      items = await _repo.items();
    } catch (e) {
      error = friendlyError(e);
    }
    uploading = false;
    notifyListeners();
  }

  static String message(Object e) =>
      e is PostgrestException && e.code == '23505'
      ? 'Server sudah punya presensi karyawan ini di tanggal tersebut'
      : friendlyError(e);
}
