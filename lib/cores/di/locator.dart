import 'dart:developer';

import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import '../../features/attendance/data/repository/attendance_repository.dart';
import '../../features/history/data/repository/history_repository.dart';
import '../../features/master_data/data/repository/employee_repository.dart';
import '../../features/upload/data/repository/upload_repository.dart';
import '../services/camera_service.dart';
import '../services/face_detector_service.dart';
import '../services/location_service.dart';
import '../services/ml_service.dart';
import '../services/sqlite_service.dart';
import '../services/supabase_service.dart';
import '../services/sync_data_service.dart';

final locator = GetIt.instance;

void setupLocator() {
  locator
    ..registerLazySingleton(SqliteService.new)
    ..registerLazySingleton(SupabaseService.new)
    ..registerLazySingleton(MlService.new)
    ..registerLazySingleton(CameraService.new)
    ..registerLazySingleton(FaceDetectorService.new)
    ..registerLazySingleton(LocationService.new)
    ..registerLazySingleton(
      () => SyncDataService(locator(), locator(), locator()),
    );

  locator.registerLazySingleton(() => EmployeeRepository(locator(), locator()));
  locator.registerLazySingleton(() => AttendanceRepository(locator()));
  locator.registerLazySingleton(() => HistoryRepository(locator()));
  locator.registerLazySingleton(() => UploadRepository(locator(), locator()));
}

Future<void> initializeServices() async {
  try {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SupabaseService.init();
  } catch (e) {
    log("[Init] Error on initializeServices: $e");
  }
}
