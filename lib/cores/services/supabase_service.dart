import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../configs/app_constants.dart';

class SupabaseService {
  static Future<void> init() => Supabase.initialize(
    url: AppConstants.supabaseUrl,
    publishableKey: AppConstants.supabaseKey,
  );

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> ensureSignedIn() async {
    if (_client.auth.currentSession != null) return;
    await _client.auth.signInWithPassword(
      email: AppConstants.supabaseEmail,
      password: AppConstants.supabasePassword,
    );
  }

  /// Dipaginasi karena PostgREST membatasi jumlah baris per request.
  Future<List<Map<String, dynamic>>> selectAll(
    String table, {
    String columns = '*',
    String orderBy = 'id',
  }) async {
    await ensureSignedIn();
    const page = 500;
    final rows = <Map<String, dynamic>>[];
    while (true) {
      final batch = await _client
          .from(table)
          .select(columns)
          .order(orderBy, ascending: true)
          .range(rows.length, rows.length + page - 1);
      rows.addAll(batch);
      if (batch.length < page) return rows;
    }
  }

  Future<Map<String, dynamic>?> findById(String table, int id) async {
    await ensureSignedIn();
    return _client.from(table).select().eq('id', id).maybeSingle();
  }

  Future<Map<String, dynamic>> insert(
    String table,
    Map<String, dynamic> values,
  ) async {
    await ensureSignedIn();
    return _client.from(table).insert(values).select().single();
  }

  Future<void> update(String table, int id, Map<String, dynamic> values) async {
    await ensureSignedIn();
    // single() membuat update 0 baris menjadi error
    await _client.from(table).update(values).eq('id', id).select().single();
  }

  Future<void> upsert(
    String table,
    Map<String, dynamic> values, {
    required String onConflict,
  }) async {
    await ensureSignedIn();
    // id server "generated always": id lokal tidak boleh dikirim
    await _client
        .from(table)
        .upsert({...values}..remove('id'), onConflict: onConflict);
  }

  Future<void> upload(
    String bucket,
    String path,
    Uint8List bytes, {
    bool overwrite = false,
  }) async {
    await ensureSignedIn();
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: 'image/jpeg',
            upsert: overwrite,
          ),
        );
  }

  Future<Uint8List> download(String bucket, String path) async {
    await ensureSignedIn();
    return _client.storage.from(bucket).download(path);
  }

  Future<void> removeFile(String bucket, String path) async {
    await ensureSignedIn();
    await _client.storage.from(bucket).remove([path]);
  }
}
