import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:korindo/cores/services/image_handler.dart';
import 'package:korindo/features/master_data/data/model/employee.dart';

void main() {
  final embedding = Float32List.fromList(List.generate(192, (i) => i / 1000));

  test('JSON Supabase: angka int dan double menjadi Float32List', () {
    final e = Employee.fromSupabase({
      'id': 1,
      'employee_id': 'A1',
      'name': 'Yoga',
      'face_url': 'A1/1.jpg',
      'face_data': [0, 0.5, -1],
    });
    expect(e.faceData, Float32List.fromList([0, 0.5, -1]));
    expect(e.hasFace, isTrue);
  });

  test('JSON tanpa data wajah dan URL kosong dianggap belum terdaftar', () {
    final e = Employee.fromSupabase({
      'id': 1,
      'employee_id': 'A1',
      'name': 'Yoga',
      'face_url': '',
    });
    expect(e.faceData, isNull);
    expect(e.hasFace, isFalse);
  });

  test('map SQLite bolak-balik tanpa kehilangan data', () {
    final original = Employee(
      id: 1,
      employeeId: 'A1',
      name: 'Yoga',
      faceUrl: 'A1/1.jpg',
      faceBytes: Uint8List.fromList([1, 2]),
      faceData: embedding,
      lastSync: DateTime.utc(2026, 12, 30, 1),
    );
    final copy = Employee.fromMap(original.toMap());
    expect(copy.faceData, embedding);
    expect(copy.faceBytes, [1, 2]);
    expect(copy.lastSync, original.lastSync);
    expect(copy.employeeId, 'A1');
  });

  test('BLOB dengan offset tidak kelipatan 4 tetap terbaca', () {
    final bytes = ImageHandler.embeddingToBytes(embedding);
    final padded = Uint8List(bytes.length + 1)
      ..setRange(1, bytes.length + 1, bytes);
    expect(
      ImageHandler.bytesToEmbedding(Uint8List.sublistView(padded, 1)),
      embedding,
    );
  });

  test('last_sync null tidak ikut ditulis, field wajah null tetap ditulis', () {
    final map = const Employee(id: 1, employeeId: 'A1', name: 'Yoga').toMap();
    expect(map.containsKey('last_sync'), isFalse);
    expect(map.containsKey('face_data'), isTrue);
    expect(map['face_data'], isNull);
  });
}
