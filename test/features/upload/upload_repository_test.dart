import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:korindo/features/upload/data/repository/upload_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeSupabase remote;
  late FakeSqlite db;
  late UploadRepository repo;

  Map<String, Object?> row(
    String key, {
    String? status = 'pending',
    String? checkOut = '2026-12-30T10:00:00.000Z',
    String? uploadedAt,
    int employee = 1,
  }) => {
    'id': 50,
    'employee_id': employee,
    'unique_key': key,
    'attendance_date': '2026-12-30',
    'check_in': '2026-12-30T01:00:00.000Z',
    'check_out': checkOut,
    'check_in_image_bytes': Uint8List(1),
    'check_out_image_bytes': Uint8List(1),
    'upload_status': status,
    'uploaded_at': uploadedAt,
  };
  List<Map<String, Object?>> rows() => db.tables['attendances']!;
  Object? status(int i) => rows()[i]['upload_status'];

  setUp(() {
    remote = FakeSupabase();
    db = FakeSqlite();
    repo = UploadRepository(remote, db);
    db.tables['employees']!.add(employeeRow(1, name: 'Yoga'));
  });

  test('items hanya record lengkap, dengan nilai cadangan', () async {
    rows().addAll([
      row('a', status: null, uploadedAt: 'rusak', employee: 9),
      row('belum', status: null, checkOut: null),
    ]);
    final item = (await repo.items()).single;
    expect(item.uniqueKey, 'a');
    expect(item.name, '-');
    expect(item.status, 'pending');
    expect(item.uploadedAt, isNull);
  });

  test('tidak ada data: hasil kosong dan progres 0/0', () async {
    final progress = <(int, int)>[];
    final result = await repo.uploadAll(
      onProgress: (d, t) => progress.add((d, t)),
    );
    expect(result.succeeded, isEmpty);
    expect(result.failed, isEmpty);
    expect(progress, [(0, 0)]);
  });

  test('sukses: foto boleh timpa, payload benar, status uploaded', () async {
    rows().add(row('a'));
    await repo.uploadAll();

    expect(remote.uploads.map((u) => u.path), ['a_in.jpg', 'a_out.jpg']);
    expect(remote.uploads.every((u) => u.overwrite), isTrue);
    expect(remote.uploads.every((u) => u.bucket == 'attendance'), isTrue);

    final sent = remote.upserts.single;
    expect(sent.onConflict, 'unique_key');
    expect(sent.values['check_in_image_path'], 'a_in.jpg');
    expect(sent.values['check_out_image_path'], 'a_out.jpg');
    for (final key in [
      'id',
      'upload_status',
      'uploaded_at',
      'check_in_image_bytes',
      'check_out_image_bytes',
    ]) {
      expect(sent.values.containsKey(key), isFalse, reason: key);
    }
    expect(status(0), 'uploaded');
    expect(DateTime.tryParse(rows()[0]['uploaded_at'] as String), isNotNull);
  });

  test('hanya pending dan failed yang dikirim', () async {
    rows().addAll([
      row('p'),
      row('f', status: 'failed'),
      row('u', status: 'uploaded'),
      row('x', status: null, checkOut: null),
    ]);
    await repo.uploadAll();
    expect(remote.upserts.map((u) => u.values['unique_key']), ['p', 'f']);
  });

  test('satu gagal tidak menghentikan lain, lalu bisa diulang', () async {
    rows().addAll([row('a'), row('b')]);
    remote.fail = (op, key) =>
        op == 'upsert' && key == 'a' ? StateError('x') : null;

    final progress = <(int, int)>[];
    final first = await repo.uploadAll(
      onProgress: (d, t) => progress.add((d, t)),
    );
    expect(first.failed.single.item.uniqueKey, 'a');
    expect([status(0), status(1)], ['failed', 'uploaded']);
    expect(rows()[0]['check_in_image_bytes'], isNotNull);
    expect(progress, [(0, 2), (1, 2), (2, 2)]);

    remote.fail = null;
    final retry = await repo.uploadAll();
    expect(retry.succeeded.single.uniqueKey, 'a');
    expect(status(0), 'uploaded');
  });

  test('gagal upload foto: upsert tidak dijalankan', () async {
    rows().add(row('a'));
    remote.fail = (op, _) => op == 'upload' ? StateError('offline') : null;
    await repo.uploadAll();
    expect(remote.upserts, isEmpty);
    expect(status(0), 'failed');
  });

  test('foto lokal hilang: record ditandai failed', () async {
    rows().add(row('a')..['check_out_image_bytes'] = null);
    final result = await repo.uploadAll();
    expect(result.failed, hasLength(1));
    expect(status(0), 'failed');
  });

  test('bentrok karyawan dan tanggal diteruskan sebagai 23505', () async {
    rows().add(row('a'));
    remote.fail = (op, _) => op == 'upsert'
        ? const PostgrestException(message: 'duplicate', code: '23505')
        : null;
    final result = await repo.uploadAll();
    expect((result.failed.single.error as PostgrestException).code, '23505');
    expect(status(0), 'failed');
  });

  test('panggilan bersamaan memakai satu proses', () async {
    rows().add(row('a'));
    final first = repo.uploadAll();
    final second = repo.uploadAll();
    expect(identical(first, second), isTrue);
    await first;
    expect(remote.upserts, hasLength(1));
  });
}
