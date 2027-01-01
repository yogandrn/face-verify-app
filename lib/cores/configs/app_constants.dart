abstract final class AppConstants {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const supabaseEmail = String.fromEnvironment('SUPABASE_EMAIL');
  static const supabasePassword = String.fromEnvironment('SUPABASE_PASSWORD');

  static final officeLatitude = double.parse(
    const String.fromEnvironment('OFFICE_LATITUDE', defaultValue: "-6.2265731"),
  );
  static final officeLongitude = double.parse(
    const String.fromEnvironment(
      'OFFICE_LONGITUDE',
      defaultValue: "106.8419331",
    ),
  );
  static final officeRadiusMeters = double.parse(
    const String.fromEnvironment('OFFICE_RADIUS_METERS', defaultValue: "100"),
  );

  static const dbName = 'korindo.db';
}

abstract final class Tables {
  static const employees = 'employees';
  static const attendances = 'attendances';
}

abstract final class EmployeeCol {
  static const id = 'id';
  static const employeeId = 'employee_id';
  static const name = 'name';
  static const faceUrl = 'face_url';
  static const faceBytes = 'face_bytes';
  static const faceData = 'face_data';
  static const lastSync = 'last_sync';
}

abstract final class AttendanceCol {
  static const id = 'id';
  static const employeeId = 'employee_id';
  static const uniqueKey = 'unique_key';
  static const date = 'attendance_date';
  static const checkIn = 'check_in';
  static const checkOut = 'check_out';
  static const checkInImageBytes = 'check_in_image_bytes';
  static const checkOutImageBytes = 'check_out_image_bytes';
  static const checkInImagePath = 'check_in_image_path';
  static const checkOutImagePath = 'check_out_image_path';
  static const statusCheckIn = 'status_check_in';
  static const statusCheckOut = 'status_check_out';
  static const checkInLatitude = 'check_in_latitude';
  static const checkInLongitude = 'check_in_longitude';
  static const checkOutLatitude = 'check_out_latitude';
  static const checkOutLongitude = 'check_out_longitude';
  static const checkInRadius = 'check_in_radius';
  static const checkOutRadius = 'check_out_radius';
  static const uploadStatus = 'upload_status';
  static const uploadedAt = 'uploaded_at';
}

abstract final class Buckets {
  static const faces = 'faces';
  static const attendance = 'attendance';
}

abstract final class UploadStatus {
  static const pending = 'pending';
  static const uploaded = 'uploaded';
  static const failed = 'failed';
}
