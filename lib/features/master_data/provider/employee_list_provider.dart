import 'package:flutter/foundation.dart';
import '../../../cores/services/sync_data_service.dart';
import '../data/model/employee.dart';
import '../data/repository/employee_repository.dart';
import 'safe_notifier.dart';

class EmployeeListProvider extends SafeNotifier {
  EmployeeListProvider(this._repo, this._sync);
  final EmployeeRepository _repo;
  final SyncDataService _sync;

  List<Employee> employees = [];
  LocalSummary? summary;
  bool loading = false;
  String? error;

  ValueListenable<SyncProgress> get syncProgress => _sync.progress;
  Future<int> sync() => _sync.sync();

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      summary = await _repo.localSummary();
      employees = await _repo.fetchAll();
    } catch (e) {
      error = friendlyError(e);
    }
    loading = false;
    notifyListeners();
  }

  /// null jika berhasil, selain itu pesan error.
  Future<String?> add(String employeeId, String name) async {
    try {
      await _repo.add(employeeId, name);
    } catch (e) {
      return friendlyError(e);
    }
    await load();
    return null;
  }
}
