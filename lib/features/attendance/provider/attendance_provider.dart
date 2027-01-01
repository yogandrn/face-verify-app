import '../../master_data/provider/safe_notifier.dart';
import '../data/repository/attendance_repository.dart';

class AttendanceProvider extends SafeNotifier {
  AttendanceProvider(this._repo);
  final AttendanceRepository _repo;

  List<EmployeeToday> items = [];
  bool loading = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      items = await _repo.todayList(DateTime.now());
    } catch (e) {
      error = friendlyError(e);
    }
    loading = false;
    notifyListeners();
  }
}
