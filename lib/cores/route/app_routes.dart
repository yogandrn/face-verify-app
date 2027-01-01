import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/attendance/data/model/attendance.dart';
import '../../features/attendance/provider/face_verification_provider.dart';
import '../../features/attendance/view/face_verification_page.dart';
import '../../features/history/data/model/history_record.dart';
import '../../features/history/view/history_detail_page.dart';
import '../../features/master_data/data/model/employee.dart';
import '../../features/master_data/provider/employee_detail_provider.dart';
import '../../features/master_data/provider/register_face_provider.dart';
import '../../features/master_data/view/employee_detail_page.dart';
import '../../features/master_data/view/register_face_page.dart';
import '../di/locator.dart';

abstract final class AppRoutes {
  static const main = '/';
  static const employeeDetail = '/employee/detail';
  static const registerFace = '/employee/register-face';
  static const verification = '/attendance/verification';
  static const historyDetail = '/history/detail';

  /// Halaman dan provider per route ditambahkan saat modul fitur dibuat.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) =>
      MaterialPageRoute(
        settings: settings,
        builder: (_) => switch (settings.name) {
          employeeDetail => ChangeNotifierProvider(
            create: (_) =>
                EmployeeDetailProvider(locator(), settings.arguments! as int),
            child: const EmployeeDetailPage(),
          ),
          registerFace => ChangeNotifierProvider(
            create: (_) => RegisterFaceProvider(
              locator(),
              locator(),
              locator(),
              locator(),
              settings.arguments! as Employee,
            ),
            child: const RegisterFacePage(),
          ),
          verification => ChangeNotifierProvider(
            create: (_) {
              final args =
                  settings.arguments!
                      as ({AttendanceType type, Employee employee});
              return FaceVerificationProvider(
                locator(),
                locator(),
                locator(),
                locator(),
                locator(),
                locator(),
                args.employee,
                args.type,
              );
            },
            child: const FaceVerificationPage(),
          ),
          historyDetail => HistoryDetailPage(
            record: settings.arguments! as HistoryRecord,
          ),
          _ => Scaffold(
            body: Center(child: Text('Halaman belum ada: ${settings.name}')),
          ),
        },
      );
}
