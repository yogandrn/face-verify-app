import 'dart:typed_data';

import '../../../../cores/configs/app_constants.dart';
import '../../../../cores/services/image_handler.dart';

class Employee {
  const Employee({
    required this.id,
    required this.employeeId,
    required this.name,
    this.faceUrl,
    this.faceBytes,
    this.faceData,
    this.lastSync,
  });

  final int id;
  final String employeeId, name;
  final String? faceUrl;
  final Uint8List? faceBytes;
  final Float32List? faceData;
  final DateTime? lastSync;

  bool get hasFace => faceUrl?.isNotEmpty ?? false;

  factory Employee.fromSupabase(Map<String, dynamic> json) {
    final data = json[EmployeeCol.faceData] as List?;
    return Employee(
      id: json[EmployeeCol.id] as int,
      employeeId: json[EmployeeCol.employeeId] as String,
      name: json[EmployeeCol.name] as String,
      faceUrl: json[EmployeeCol.faceUrl] as String?,
      faceData: data == null ? null : ImageHandler.listToEmbedding(data),
    );
  }

  factory Employee.fromMap(Map<String, Object?> map) {
    final data = map[EmployeeCol.faceData] as Uint8List?;
    final sync = map[EmployeeCol.lastSync] as String?;
    return Employee(
      id: map[EmployeeCol.id] as int,
      employeeId: map[EmployeeCol.employeeId] as String,
      name: map[EmployeeCol.name] as String,
      faceUrl: map[EmployeeCol.faceUrl] as String?,
      faceBytes: map[EmployeeCol.faceBytes] as Uint8List?,
      faceData: data == null ? null : ImageHandler.bytesToEmbedding(data),
      lastSync: sync == null ? null : DateTime.parse(sync),
    );
  }

  Map<String, Object?> toMap() => {
    EmployeeCol.id: id,
    EmployeeCol.employeeId: employeeId,
    EmployeeCol.name: name,
    EmployeeCol.faceUrl: faceUrl,
    EmployeeCol.faceBytes: faceBytes,
    EmployeeCol.faceData: faceData == null
        ? null
        : ImageHandler.embeddingToBytes(faceData!),
    // tidak dikirim jika null agar nilai lama tidak terhapus
    if (lastSync != null)
      EmployeeCol.lastSync: lastSync!.toUtc().toIso8601String(),
  };
}
