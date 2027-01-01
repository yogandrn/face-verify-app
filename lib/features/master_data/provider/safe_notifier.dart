import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SafeNotifier extends ChangeNotifier {
  bool disposed = false;

  @override
  void notifyListeners() {
    if (!disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

String friendlyError(Object e) => switch (e) {
  PostgrestException(code: '23505') => 'employee_id sudah digunakan',
  PostgrestException(:final message) => message,
  StorageException(:final message) => message,
  StateError(:final message) => message,
  _ when '$e'.contains('SocketException') => 'Tidak ada koneksi internet',
  _ => 'Terjadi kesalahan: $e',
};
