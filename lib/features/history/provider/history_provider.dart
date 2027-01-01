import '../../master_data/data/model/employee.dart';
import '../../master_data/provider/safe_notifier.dart';
import '../data/model/history_record.dart';
import '../data/repository/history_repository.dart';

class HistoryProvider extends SafeNotifier {
  HistoryProvider(this._repo);
  final HistoryRepository _repo;

  DateTime date = DateTime.now();
  int? employeeId;
  List<Employee> employees = [];
  List<HistoryRecord> records = [];
  bool loading = false;
  String? error;
  var _request = 0;

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final people = await _repo.employees();
      final result = await _repo.records(date, employeeId: employeeId);
      // abaikan hasil dari filter lama
      if (request != _request) return;
      employees = people;
      records = result;
    } catch (e) {
      if (request != _request) return;
      records = [];
      error = friendlyError(e);
    }
    loading = false;
    notifyListeners();
  }

  Future<void> setDate(DateTime value) {
    date = value;
    return load();
  }

  Future<void> setEmployee(int? id) {
    employeeId = id;
    return load();
  }
}
