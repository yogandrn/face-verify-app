import 'dart:typed_data';
import '../data/model/employee.dart';
import '../data/repository/employee_repository.dart';
import 'safe_notifier.dart';

class EmployeeDetailProvider extends SafeNotifier {
  EmployeeDetailProvider(this._repo, this.id);
  final EmployeeRepository _repo;
  final int id;

  Employee? employee;
  Uint8List? photo;
  bool loading = false, offline = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    photo = null;
    notifyListeners();
    try {
      try {
        employee = await _repo.findById(id);
        offline = false;
      } catch (e) {
        offline = true;
        error = friendlyError(e);
        employee = await _repo.findLocal(id);
      }
      if (employee?.hasFace ?? false) {
        photo = await _repo.facePhoto(employee!);
      }
    } catch (e) {
      error = friendlyError(e);
    }
    loading = false;
    notifyListeners();
  }
}
