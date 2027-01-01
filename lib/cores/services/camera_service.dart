import 'dart:isolate';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'image_handler.dart';

class CameraService {
  CameraController? _controller;
  CameraController? get controller => _controller;

  Future<void> initialize() async {
    await dispose();
    final cameras = await availableCameras();
    final front = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => throw CameraException(
        'noFrontCamera',
        'Kamera depan tidak ditemukan',
      ),
    );
    final controller = CameraController(
      front,
      ResolutionPreset.max,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );
    try {
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
    } catch (_) {
      await controller.dispose();
      rethrow;
    }
    _controller = controller;
  }

  Future<void> startStream(void Function(CameraImage) onFrame) async =>
      _controller?.startImageStream(onFrame);

  Future<void> stopStream() async {
    if (_controller?.value.isStreamingImages ?? false) {
      await _controller!.stopImageStream();
    }
  }

  /// JPEG tegak dari frame yang lolos, bukan jepretan baru.
  Future<Uint8List> captureImage(FrameData frame) => _encode(frame);

  // static: closure isolate tidak ikut menangkap controller
  static Future<Uint8List> _encode(FrameData frame) => Isolate.run(
    () => ImageHandler.encodeJpeg(ImageHandler.frameToImage(frame)),
  );

  Future<void> dispose() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
