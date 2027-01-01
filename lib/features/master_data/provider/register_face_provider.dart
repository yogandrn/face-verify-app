import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:camera/camera.dart';

import '../../../cores/services/camera_service.dart';
import '../../../cores/services/face_detector_service.dart';
import '../../../cores/services/image_handler.dart';
import '../../../cores/services/ml_service.dart';
import '../data/model/employee.dart';
import '../data/repository/employee_repository.dart';
import 'safe_notifier.dart';

typedef _Valid = ({FrameData frame, (Point<int>, Point<int>) eyes});

class RegisterFaceProvider extends SafeNotifier {
  RegisterFaceProvider(
    this._repo,
    this.camera,
    this._detector,
    this._ml,
    this.employee,
  );
  final EmployeeRepository _repo;
  final CameraService camera;
  final FaceDetectorService _detector;
  final MlService _ml;
  final Employee employee;

  bool ready = false, saving = false;
  bool _starting = false, _detecting = false, _capturing = false;
  String? error;
  _Valid? _valid;

  bool get canCapture => ready && !_capturing && _valid != null;

  Future<void> start() async {
    if (_starting || ready) return;
    _starting = true;
    error = null;
    notifyListeners();
    try {
      await _ml.initialize();
      await camera.initialize();
      if (disposed) {
        await camera.dispose();
        return;
      }
      ready = true;
      if (!_capturing) await _startStream();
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
    _valid = null;
    notifyListeners();
    await camera.dispose();
  }

  Future<void> _startStream() async {
    if (camera.controller?.value.isStreamingImages ?? true) return;
    await camera.startStream(_onFrame);
  }

  Future<void> _onFrame(CameraImage image) async {
    final controller = camera.controller;
    if (_detecting || _capturing || controller == null) return;
    _detecting = true;
    try {
      final rotation = FaceDetectorService.rotationFor(
        controller.description,
        controller.value.deviceOrientation,
      );
      final frame = _detector.toFrame(image, rotation);
      final faces = await _detector.detect(frame);
      if (_capturing || disposed) return;
      final eyes = faces.length == 1 && _detector.isFrontal(faces.first)
          ? _detector.eyes(faces.first)
          : null;
      final wasValid = _valid != null;
      _valid = eyes == null ? null : (frame: frame, eyes: eyes);
      if (wasValid != (_valid != null)) notifyListeners();
    } catch (e) {
      error = friendlyError(e);
      notifyListeners();
    } finally {
      _detecting = false;
    }
  }

  Future<Uint8List?> capture() async {
    final valid = _valid;
    if (!canCapture || valid == null) return null;
    _capturing = true;
    notifyListeners();
    try {
      await camera.stopStream();
      return await _alignJpeg(valid);
    } catch (_) {
      await resume();
      rethrow;
    }
  }

  // static agar closure isolate tidak membawa provider
  static Future<Uint8List> _alignJpeg(_Valid v) => Isolate.run(
    () => ImageHandler.encodeJpeg(
      ImageHandler.alignFace(
        ImageHandler.frameToImage(v.frame),
        v.eyes.$1,
        v.eyes.$2,
      ),
    ),
  );

  Future<void> resume() async {
    _capturing = false;
    _valid = null;
    notifyListeners();
    if (ready) await _startStream();
  }

  Future<void> save(Uint8List jpeg) async {
    saving = true;
    notifyListeners();
    try {
      final embedding = await _ml.predictFromImageBytes(jpeg);
      await _repo.saveFace(employee, jpeg, embedding);
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(camera.dispose());
    super.dispose();
  }
}
