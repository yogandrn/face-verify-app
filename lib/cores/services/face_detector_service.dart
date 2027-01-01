import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import 'image_handler.dart';

class FaceDetectorService {
  final _detector = FaceDetector(
    options: FaceDetectorOptions(enableLandmarks: true),
  );
  FaceDetector get detector => _detector;

  static int rotationFor(CameraDescription camera, DeviceOrientation o) {
    final device = switch (o) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
    };
    final sign = camera.lensDirection == CameraLensDirection.front ? 1 : -1;
    return (camera.sensorOrientation + sign * device + 360) % 360;
  }

  FrameData toFrame(CameraImage image, int rotation) =>
      FrameData(_toNv21(image), image.width, image.height, rotation);

  Uint8List _toNv21(CameraImage image) {
    final w = image.width, h = image.height;
    final size = w * h * 3 ~/ 2;
    final y = image.planes[0];
    if (image.planes.length == 1) {
      if (y.bytesPerRow == w) return y.bytes;
      final out = Uint8List(size);
      for (var row = 0; row < h * 3 ~/ 2; row++) {
        out.setRange(row * w, (row + 1) * w, y.bytes, row * y.bytesPerRow);
      }
      return out;
    }
    final u = image.planes[1], v = image.planes[2];
    final out = Uint8List(size);
    for (var row = 0; row < h; row++) {
      out.setRange(row * w, (row + 1) * w, y.bytes, row * y.bytesPerRow);
    }
    var i = w * h;
    for (var row = 0; row < h ~/ 2; row++) {
      for (var col = 0; col < w ~/ 2; col++) {
        out[i++] = v.bytes[row * v.bytesPerRow + col * v.bytesPerPixel!];
        out[i++] = u.bytes[row * u.bytesPerRow + col * u.bytesPerPixel!];
      }
    }
    return out;
  }

  Future<List<Face>> detect(FrameData f) => _detector.processImage(
    InputImage.fromBytes(
      bytes: f.nv21,
      metadata: InputImageMetadata(
        size: Size(f.width.toDouble(), f.height.toDouble()),
        rotation: InputImageRotationValue.fromRawValue(f.rotation)!,
        format: InputImageFormat.nv21,
        bytesPerRow: f.width,
      ),
    ),
  );

  (Point<int>, Point<int>)? eyes(Face face) {
    final a = face.landmarks[FaceLandmarkType.leftEye]?.position;
    final b = face.landmarks[FaceLandmarkType.rightEye]?.position;
    if (a == null || b == null) return null;

    final box = face.boundingBox;
    return (
      Point(box.left.round(), box.top.round()),
      Point(box.right.round(), box.bottom.round()),
    );
  }

  bool isFrontal(Face f) => [
    f.headEulerAngleX,
    f.headEulerAngleY,
    f.headEulerAngleZ,
  ].every((angle) => angle != null && angle.abs() <= 10);

  Future<void> close() => _detector.close();
}
