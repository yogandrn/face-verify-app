import '../../../attendance/data/model/attendance.dart';
import '../../../master_data/data/model/employee.dart';

typedef HistoryRecord = ({
  Attendance attendance,
  Employee employee,
  String? uploadStatus,
});
