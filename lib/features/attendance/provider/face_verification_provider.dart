import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../../cores/services/camera_service.dart';
import '../../../cores/services/face_detector_service.dart';
import '../../../cores/services/image_handler.dart';
import '../../../cores/services/location_service.dart';
import '../../../cores/services/ml_service.dart';
import '../../master_data/data/model/employee.dart';
import '../../master_data/data/repository/employee_repository.dart';
import '../../master_data/provider/safe_notifier.dart';
import '../data/model/attendance.dart';
import '../data/repository/attendance_repository.dart';

class FaceVerificationProvider extends SafeNotifier {
  FaceVerificationProvider(
    this._repo,
    this._employees,
    this.camera,
    this._detector,
    this._ml,
    this._location,
    this.employee,
    this.type,
  );

  final AttendanceRepository _repo;
  final EmployeeRepository _employees;
  final CameraService camera;
  final FaceDetectorService _detector;
  final MlService _ml;
  final LocationService _location;
  final Employee employee;
  final AttendanceType type;

  bool ready = false, submitting = false;
  bool _starting = false, _processing = false, _captured = false;
  String? error;
  String hint = 'Arahkan wajah ke kamera';
  Float32List? _reference;
  FrameData? _matched;

  bool get canCapture => ready && !_captured && _matched != null;

  Future<void> start() async {
    if (_starting || ready) return;
    _starting = true;
    error = null;
    notifyListeners();
    try {
      await _ml.initialize();
      await camera.initialize();
      _reference = (await _employees.findLocal(employee.id))?.faceData;
      if (_reference == null) throw StateError('Data wajah belum ada');
      if (disposed) {
        await camera.dispose();
        return;
      }
      ready = true;
      if (!_captured) await _startStream();
    } catch (e) {
      error = e is CameraException
          ? e.description ?? 'Kamera gagal dibuka'
          : friendlyError(e);
    } finally {
      _starting = false;
      notifyListeners();
    }
  }

  Future<void> release() async {
    if (!ready) return;
    ready = false;
    _matched = null;
    notifyListeners();
    await camera.dispose();
  }

  Future<void> _startStream() async {
    if (camera.controller?.value.isStreamingImages ?? true) return;
    await camera.startStream(_onFrame);
  }

  Future<void> _onFrame(CameraImage image) async {
    final controller = camera.controller;
    if (_processing || _captured || controller == null) return;
    _processing = true;
    try {
      final frame = _detector.toFrame(
        image,
        FaceDetectorService.rotationFor(
          controller.description,
          controller.value.deviceOrientation,
        ),
      );
      final faces = await _detector.detect(frame);
      final eyes = faces.length == 1 ? _detector.eyes(faces.first) : null;
      if (eyes == null) {
        _update(
          null,
          faces.length > 1 ? 'Hanya boleh satu wajah' : 'Wajah tidak ditemukan',
        );
        return;
      }
      final embedding = await _ml.predictFromCameraImage(
        frame,
        eyes.$1,
        eyes.$2,
      );
      if (embedding == null) return;
      final match = MlService.isMatch(embedding, _reference!);
      debugPrint("[FaceVerificationProvider] isMatch : $match");
      _update(
        match ? frame : null,
        match ? 'Wajah cocok' : 'Wajah tidak cocok',
      );
    } catch (e) {
      _update(null, friendlyError(e));
    } finally {
      _processing = false;
    }
  }

  void _update(FrameData? frame, String message) {
    if (_captured || disposed) return;
    final changed = (frame != null) != (_matched != null) || message != hint;
    _matched = frame;
    hint = message;
    if (changed) notifyListeners();
  }

  /// Foto diambil dari frame yang lolos.
  Future<Uint8List?> capture() async {
    final frame = _matched;
    if (!canCapture || frame == null) return null;
    _captured = true;
    notifyListeners();
    try {
      await camera.stopStream();
      return await camera.captureImage(frame);
    } catch (_) {
      await resume();
      rethrow;
    }
  }

  Future<void> resume() async {
    _captured = false;
    _matched = null;
    notifyListeners();
    if (ready) await _startStream();
  }

  Future<void> submit(Uint8List photo) async {
    submitting = true;
    notifyListeners();
    try {
      final position = await _location.current();
      final distance = _location.distanceFromOffice(position);
      if (!_location.isInsideOffice(distance)) {
        throw LocationException(
          'Di luar radius kantor (${distance.round()} m)',
        );
      }
      await _repo.record(
        employee: employee,
        type: type,
        photo: photo,
        latitude: position.latitude,
        longitude: position.longitude,
        radius: distance,
        now: DateTime.now(),
      );
    } finally {
      submitting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(camera.dispose());
    super.dispose();
  }
}
