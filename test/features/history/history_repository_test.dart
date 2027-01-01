import 'package:flutter_test/flutter_test.dart';
import 'package:korindo/features/history/data/repository/history_repository.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeSqlite db;
  late HistoryRepository repo;
  final date = DateTime(2026, 12, 30);

  Map<String, Object?> row(int employee, String day, [String? status]) => {
    'employee_id': employee,
    'unique_key': '$employee-$day',
    'attendance_date': day,
    'upload_status': status,
  };

  setUp(() {
    db = FakeSqlite();
    repo = HistoryRepository(db);
    db.tables['employees']!.addAll([employeeRow(1), employeeRow(2)]);
    db.tables['attendances']!.addAll([
      row(1, '2026-12-30', 'uploaded'),
      row(2, '2026-12-30'),
      row(1, '2026-12-29', 'failed'),
    ]);
  });

  test('filter tanggal saja', () async {
    final list = await repo.records(date);
    expect(list.map((r) => r.employee.id), [1, 2]);
    expect(list.map((r) => r.uploadStatus), ['uploaded', null]);
  });

  test('filter tanggal dan karyawan', () async {
    final list = await repo.records(date, employeeId: 2);
    expect(list.single.attendance.uniqueKey, '2-2026-12-30');
  });

  test('tidak ada hasil', () async {
    expect(await repo.records(DateTime(2026, 1, 1)), isEmpty);
    expect(await repo.records(date, employeeId: 9), isEmpty);
  });

  test('meminta urutan jam masuk terbaru, tanpa kolom BLOB', () async {
    await repo.records(date);
    final q = db.queries.last;
    expect(q.orderBy, 'check_in DESC');
    expect(q.columns!.where((c) => c.contains('bytes')), isEmpty);
  });

  test('daftar karyawan untuk dropdown', () async {
    final list = await repo.employees();
    expect(list.map((e) => e.name), ['Nama 1', 'Nama 2']);
  });
}
